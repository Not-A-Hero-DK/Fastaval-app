import 'dart:async';
import 'dart:convert';

import 'package:fastaval_app/firebase_options.dart';
import 'package:fastaval_app/services/local_storage.service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:get/get.dart';

const _defaultApi = 'https://infosys.fastaval.dk/api';
String get baseUrl => ConfigService.instance.requireApi();

enum GuestInfoStatus { loading, fresh, stale, unavailable }

/// The public event configuration supplied by the organisers, with its source
/// timestamp. Never reuse information from a different event year or silently
/// replace missing contact details with guesses.
class GuestConfigSnapshot {
  static const maxAge = Duration(days: 7);
  final DateTime fetchedAt;
  final List<String> dates;
  final List<Map<String, dynamic>> boxes;
  final List<dynamic> openingHours;

  const GuestConfigSnapshot._({
    required this.fetchedAt,
    required this.dates,
    required this.boxes,
    required this.openingHours,
  });

  factory GuestConfigSnapshot.fromJson(
      Map<String, dynamic> json, DateTime now) {
    final fetchedAt = DateTime.parse(json['fetchedAt'] as String);
    if (fetchedAt.isAfter(now) || now.difference(fetchedAt) > maxAge) {
      throw const FormatException('Event configuration is expired');
    }
    final rawDates = json['dates'] as List<dynamic>;
    final dates = rawDates.cast<String>().toSet().toList()..sort();
    if (dates.isEmpty ||
        dates.length > 14 ||
        dates.any((day) {
          final date = DateTime.tryParse(day);
          return date == null ||
              date.year != now.year ||
              date.toIso8601String().substring(0, 10) != day;
        })) {
      throw const FormatException('Missing or invalid event dates');
    }
    final rawBoxes = json['boxes'];
    final boxes = <Map<String, dynamic>>[];
    if (rawBoxes is List) {
      for (final box in rawBoxes.whereType<Map<String, dynamic>>()) {
        final rawItems = box['items'];
        if (rawItems is! List) continue;
        final items = <Map<String, dynamic>>[];
        for (final item in rawItems.whereType<Map<String, dynamic>>()) {
          final text = item['text'];
          final value = item['value'];
          final display = item['valueDisplay'] ?? value;
          if (text is! String ||
              text.isEmpty ||
              display is! String ||
              display.isEmpty) continue;
          if (item['type'] == 'phone' &&
              (value is! String ||
                  (!RegExp(r'^\+?[0-9 ()-]{3,30}$').hasMatch(value) ||
                      value.replaceAll(RegExp(r'[^0-9]'), '').length < 3))) {
            continue;
          }
          if (item['type'] == 'email' &&
              (value is! String ||
                  !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value))) {
            continue;
          }
          items.add(item);
        }
        if (items.isNotEmpty) boxes.add({...box, 'items': items});
      }
    }
    final rawOpening = json['openingHours'];
    return GuestConfigSnapshot._(
      fetchedAt: fetchedAt,
      dates: dates,
      boxes: boxes,
      openingHours: rawOpening is List ? rawOpening : [],
    );
  }

  bool get hasSafetyContact => boxes.any((box) =>
      (box['title'] == 'info.safe.title' || box['icon'] == 'phone') &&
      (box['items'] as List)
          .any((item) => item['type'] == 'phone' || item['type'] == 'email'));

  Map<String, dynamic> toJson() => {
        'fetchedAt': fetchedAt.toIso8601String(),
        'dates': dates,
        'boxes': boxes,
        'openingHours': openingHours,
      };
}

class ConfigService {
  ConfigService({
    LocalStorageService? storage,
    Future<Map<String, dynamic>> Function()? fetch,
    DateTime Function()? now,
    bool? scheduleExpiry,
  })  : _storage = storage ?? LocalStorageService(),
        _fetch = fetch ?? _fetchRemote,
        _now = now ?? DateTime.now,
        _scheduleExpiry = scheduleExpiry ?? (now == null);

  static final ConfigService instance = ConfigService();
  static const cacheKey = 'FASTAVAL_GUEST_CONFIGURATION_V1';
  final LocalStorageService _storage;
  final Future<Map<String, dynamic>> Function() _fetch;
  final DateTime Function() _now;
  final bool _scheduleExpiry;
  Timer? _expiryTimer;
  final snapshot = Rx<GuestConfigSnapshot?>(null);
  final status = GuestInfoStatus.loading.obs;
  final isRefreshing = false.obs;
  final _apiAvailable = false.obs;
  final apiGeneration = 0.obs;
  DateTime? _apiFetchedAt;
  RxBool get apiAvailable {
    final info = snapshot.value;
    if (info != null && _expired(info.fetchedAt)) _expireSnapshot();
    final fetchedAt = _apiFetchedAt;
    if (fetchedAt != null && _expired(fetchedAt)) {
      _invalidateApi();
    }
    return _apiAvailable;
  }

  bool _expired(DateTime fetchedAt) =>
      fetchedAt.isAfter(_now()) ||
      _now().difference(fetchedAt) > GuestConfigSnapshot.maxAge;

  void _expireSnapshot() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    _invalidateApi();
    snapshot.value = null;
    status.value = GuestInfoStatus.unavailable;
  }

  void _scheduleSnapshotExpiry(GuestConfigSnapshot info) {
    _expiryTimer?.cancel();
    if (_scheduleExpiry) {
      final remaining =
          info.fetchedAt.add(GuestConfigSnapshot.maxAge).difference(_now());
      _expiryTimer = Timer(remaining, _expireSnapshot);
    }
  }

  void _invalidateApi() {
    if (_apiAvailable.value) {
      _apiAvailable.value = false;
      apiGeneration.value++;
    }
    _apiFetchedAt = null;
  }

  String requireApi() {
    if (!apiAvailable.value) {
      throw StateError('Event API is unavailable');
    }
    return _api;
  }

  Future<void>? _activeRefresh;
  String _api = _defaultApi;

  Future<void> initConfig() async {
    isRefreshing.value = true;
    try {
      final cached = await _storage
          .getString(cacheKey)
          .timeout(const Duration(seconds: 2));
      if (cached.isNotEmpty) {
        snapshot.value = GuestConfigSnapshot.fromJson(
          jsonDecode(cached) as Map<String, dynamic>,
          _now(),
        );
        status.value = GuestInfoStatus.stale;
        _scheduleSnapshotExpiry(snapshot.value!);
      }
    } catch (_) {
      // Invalid, expired or inaccessible cached data is not displayed.
    }
    await refresh();
  }

  Future<void> refresh() => _activeRefresh ??= _refresh().whenComplete(() {
        _activeRefresh = null;
      });

  Future<void> _refresh() async {
    isRefreshing.value = true;
    if (snapshot.value == null) status.value = GuestInfoStatus.loading;
    try {
      final startedAt = _now();
      final data = await _fetch().timeout(const Duration(seconds: 12));
      final next = GuestConfigSnapshot.fromJson(data, _now());
      final api = data['api'];
      final uri = api is String ? Uri.tryParse(api) : null;
      final fetchedAt = DateTime.tryParse(data['fetchedAt']?.toString() ?? '');
      final now = _now();
      if (uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty &&
          !uri.hasQuery &&
          !uri.hasFragment &&
          fetchedAt != null &&
          !fetchedAt.isAfter(now) &&
          now.difference(fetchedAt) <= GuestConfigSnapshot.maxAge) {
        final nextApi = api as String;
        if (_api != nextApi) _invalidateApi();
        _api = nextApi;
        _apiFetchedAt = fetchedAt;
        _apiAvailable.value = true;
      } else {
        _invalidateApi();
      }
      snapshot.value = next;
      _scheduleSnapshotExpiry(next);
      // A successful SDK call can reuse its local cache; distinguish it from a
      // fresh server response and retain the actual source timestamp.
      status.value = next.fetchedAt.isBefore(
        startedAt.subtract(const Duration(seconds: 2)),
      )
          ? GuestInfoStatus.stale
          : GuestInfoStatus.fresh;
      try {
        await _storage
            .setString(cacheKey, jsonEncode(next.toJson()))
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        // A storage failure must not discard the current in-memory information.
      }
    } catch (_) {
      _invalidateApi();
      final existing = snapshot.value;
      if (existing != null &&
          existing.dates.every(
            (day) => DateTime.parse(day).year == _now().year,
          ) &&
          !existing.fetchedAt.isAfter(_now()) &&
          _now().difference(existing.fetchedAt) <= GuestConfigSnapshot.maxAge) {
        status.value = GuestInfoStatus.stale;
      } else {
        _expireSnapshot();
      }
    } finally {
      isRefreshing.value = false;
    }
  }

  static Future<Map<String, dynamic>> _fetchRemote() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform);
    }
    final remote = FirebaseRemoteConfig.instance;
    await remote.setDefaults({
      'API': _defaultApi,
      'dates': '[]',
      'info_screen_boxes': '[]',
      'info_opening_hours': '[]',
    });
    await remote.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(seconds: 10),
      minimumFetchInterval: const Duration(hours: 1),
    ));
    await remote.fetchAndActivate();
    if (remote.lastFetchStatus != RemoteConfigFetchStatus.success) {
      throw StateError('Event configuration was not refreshed');
    }
    dynamic parse(String key) {
      try {
        return jsonDecode(remote.getString(key));
      } catch (_) {
        return null;
      }
    }

    return {
      'fetchedAt': remote.lastFetchTime.toIso8601String(),
      'dates': parse('dates'),
      'boxes': parse('info_screen_boxes'),
      'openingHours': parse('info_opening_hours'),
      'api': remote.getString('API'),
    };
  }

  String getRemoteConfig(String key) => key == 'API' ? _api : '';

  List<String> getDates() => snapshot.value?.dates ?? [];

  List<dynamic> getInfoScreenBoxes() => snapshot.value?.boxes ?? [];

  Map<String, Map<String, String>> getServiceOpeningHours() {
    final result = <String, Map<String, String>>{};
    for (final obj in (snapshot.value?.openingHours ?? [])
        .whereType<Map<String, dynamic>>()) {
      final raw = obj['serviceHours'];
      if (raw is! Map<String, dynamic>) continue;
      for (final entry in raw.entries) {
        final dayMap = entry.value;
        if (dayMap is! Map<String, dynamic>) continue;
        final days = <String, String>{};
        for (final day in dayMap.entries) {
          if (day.value is String) days[day.key] = day.value;
        }
        if (days.isNotEmpty) result[entry.key] = days;
      }
    }
    return result;
  }

  Map<String, dynamic> getStoreOpeningHours() {
    final result = <String, dynamic>{};
    for (final obj in (snapshot.value?.openingHours ?? [])
        .whereType<Map<String, dynamic>>()) {
      final raw = obj['storeHours'];
      if (raw is! Map<String, dynamic>) continue;
      for (final entry in raw.entries) {
        if (entry.value is Map<String, dynamic>)
          result[entry.key] = entry.value;
      }
    }
    return result;
  }
}
