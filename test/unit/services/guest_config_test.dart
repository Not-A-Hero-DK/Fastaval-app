import 'dart:async';
import 'dart:convert';

import 'package:fastaval_app/services/config.service.dart';
import 'package:fastaval_app/services/local_storage.service.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryStorage extends LocalStorageService {
  String value = '';

  @override
  Future<String> getString(String key) async => value;

  @override
  Future<void> setString(String key, String data) async {
    value = data;
  }
}

final now = DateTime.utc(2027, 3, 24, 10);

Map<String, dynamic> fixture({DateTime? fetchedAt, List<dynamic>? dates}) => {
      'fetchedAt': (fetchedAt ?? now).toIso8601String(),
      'dates': dates ?? ['2027-03-24', '2027-03-25'],
      'boxes': [
        {
          'title': 'info.safe.title',
          'icon': 'phone',
          'items': [
            {
              'text': 'info.safe.email',
              'type': 'email',
              'value': 'example@example.invalid'
            },
            {'text': 'invalid', 'type': 'phone', 'value': 'no number'},
            'bad entry',
          ],
        },
        {'title': 'malformed', 'items': 7},
      ],
      'openingHours': [
        {
          'serviceHours': {
            'information': {'day1': '12:00', 'day2': 9},
            'broken': false
          }
        },
        {
          'storeHours': {
            'kiosk': {'title': 'Mock kiosk', 'day1': '17:00'},
            'broken': 42
          }
        },
      ],
      'api': 'https://example.invalid/api',
    };

void main() {
  test(
      'fresh install with an unresolved or failed network has an explicit state',
      () async {
    final completer = Completer<Map<String, dynamic>>();
    final config = ConfigService(
        storage: MemoryStorage(),
        fetch: () => completer.future,
        now: () => now);
    final loading = config.initConfig();
    expect(config.status.value, GuestInfoStatus.loading);
    expect(config.getInfoScreenBoxes(), isEmpty);
    await Future<void>.delayed(Duration.zero);
    completer.completeError(StateError('offline'));
    await loading;
    expect(config.status.value, GuestInfoStatus.unavailable);
    expect(config.getDates(), isEmpty);
    expect(config.isRefreshing.value, isFalse);
  });

  test(
      'valid remote source saves a bounded snapshot and ignores malformed optional records',
      () async {
    final storage = MemoryStorage();
    final config = ConfigService(
        storage: storage, fetch: () async => fixture(), now: () => now);
    await config.initConfig();
    expect(config.status.value, GuestInfoStatus.fresh);
    expect(config.getDates(), ['2027-03-24', '2027-03-25']);
    expect(config.getInfoScreenBoxes().single['items'], hasLength(1));
    expect(config.snapshot.value!.hasSafetyContact, isTrue);
    expect(config.getServiceOpeningHours(), {
      'information': {'day1': '12:00'}
    });
    expect(config.getStoreOpeningHours().keys, ['kiosk']);
    expect(config.getRemoteConfig('API'), 'https://example.invalid/api');
    expect(jsonDecode(storage.value).containsKey('api'), isFalse);
    final restarted = ConfigService(
        storage: storage,
        fetch: () async => throw StateError('offline'),
        now: () => now);
    await restarted.initConfig();
    expect(restarted.status.value, GuestInfoStatus.stale);
    expect(restarted.getDates(), config.getDates());
    expect(restarted.getInfoScreenBoxes(), config.getInfoScreenBoxes());
    expect(restarted.getRemoteConfig('API'), 'https://infosys.fastaval.dk/api');
  });

  test(
      'expired, prior-year, invalid calendar and malformed configurations fail closed',
      () async {
    for (final data in [
      fixture(fetchedAt: now.subtract(const Duration(days: 8))),
      fixture(dates: ['2026-03-24']),
      fixture(dates: ['2027-02-31']),
      fixture(dates: [1, null]),
      fixture(dates: []),
    ]) {
      final storage = MemoryStorage()..value = jsonEncode(data);
      final config = ConfigService(
          storage: storage, fetch: () async => data, now: () => now);
      await config.initConfig();
      expect(config.status.value, GuestInfoStatus.unavailable);
      expect(config.getDates(), isEmpty);
      expect(config.getInfoScreenBoxes(), isEmpty);
    }
  });

  test(
      'SDK-returned older fetch has stale status and retry recovers without duplicates',
      () async {
    var calls = 0;
    final storage = MemoryStorage();
    final config = ConfigService(
        storage: storage,
        now: () => now,
        fetch: () async {
          calls++;
          if (calls == 1)
            return fixture(
                fetchedAt: now.subtract(const Duration(minutes: 10)));
          return fixture();
        });
    await config.initConfig();
    expect(config.status.value, GuestInfoStatus.stale);
    final first = config.refresh();
    final second = config.refresh();
    await Future.wait([first, second]);
    expect(calls, 2);
    expect(config.status.value, GuestInfoStatus.fresh);
  });
  testWidgets(
      'a slow request is bounded, and its late completion cannot publish data',
      (tester) async {
    final pending = Completer<Map<String, dynamic>>();
    final config = ConfigService(
        storage: MemoryStorage(), fetch: () => pending.future, now: () => now);
    final load = config.initConfig();
    await tester.pump();
    expect(config.status.value, GuestInfoStatus.loading);
    await tester.pump(const Duration(seconds: 13));
    await load;
    expect(config.status.value, GuestInfoStatus.unavailable);
    pending.complete(fixture());
    await tester.pump();
    expect(config.status.value, GuestInfoStatus.unavailable);
    expect(config.getInfoScreenBoxes(), isEmpty);
  });
  test(
      'a recent safety box without a valid contact is not presented as verified contact information',
      () async {
    final data = fixture()
      ..['boxes'] = [
        {
          'title': 'info.safe.title',
          'icon': 'phone',
          'items': [
            {'text': 'note', 'value': 'Example note'},
            {'text': 'bad phone', 'type': 'phone', 'value': 'unknown'}
          ]
        }
      ];
    final config = ConfigService(
        storage: MemoryStorage(), fetch: () async => data, now: () => now);
    await config.initConfig();
    expect(config.status.value, GuestInfoStatus.fresh);
    expect(config.snapshot.value!.hasSafetyContact, isFalse);
    expect(config.apiAvailable.value, isTrue);
  });

  test('expired or malformed API metadata cannot enable private sign in',
      () async {
    for (final data in [
      fixture(fetchedAt: now.subtract(const Duration(days: 8))),
      fixture()..['api'] = 'https://example.invalid/api?unexpected=1'
    ]) {
      final config = ConfigService(
          storage: MemoryStorage(), fetch: () async => data, now: () => now);
      await config.initConfig();
      expect(config.apiAvailable.value, isFalse);
    }
  });
  test('expiry and refresh errors revoke previously available API', () async {
    var clock = now;
    var fail = false;
    final config = ConfigService(
      storage: MemoryStorage(),
      now: () => clock,
      fetch: () async {
        if (fail) throw StateError('offline');
        return fixture(fetchedAt: clock);
      },
    );
    await config.initConfig();
    expect(config.apiAvailable.value, isTrue);
    final generation = config.apiGeneration.value;
    clock = clock.add(const Duration(days: 8));
    fail = true;
    await config.refresh();
    expect(config.apiAvailable.value, isFalse);
    expect(config.apiGeneration.value, greaterThan(generation));
    expect(config.requireApi, throwsStateError);
  });
  test(
    'an unverified refresh revokes a previously valid API even before expiry',
    () async {
      var fail = false;
      final config = ConfigService(
        storage: MemoryStorage(),
        now: () => now,
        fetch: () async {
          if (fail) throw StateError('offline');
          return fixture();
        },
      );
      await config.initConfig();
      expect(config.apiAvailable.value, isTrue);
      fail = true;
      await config.refresh();
      expect(config.status.value, GuestInfoStatus.stale);
      expect(config.apiAvailable.value, isFalse);
      expect(config.requireApi, throwsStateError);
    },
  );
  testWidgets(
      'an open guest screen loses expired snapshot and API without refresh',
      (tester) async {
    var clock = now;
    final config = ConfigService(
      storage: MemoryStorage(),
      now: () => clock,
      scheduleExpiry: true,
      fetch: () async => fixture(
          fetchedAt: now
              .subtract(const Duration(days: 7) - const Duration(seconds: 1))),
    );
    final load = config.initConfig();
    await tester.pump();
    await load;
    expect(config.snapshot.value, isNotNull);
    expect(config.apiAvailable.value, isTrue);
    clock = clock.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    // Check the snapshot first: the timer, not a lazy API getter, expired it.
    expect(config.snapshot.value, isNull);
    expect(config.status.value, GuestInfoStatus.unavailable);
    expect(config.apiAvailable.value, isFalse);
    expect(config.getDates(), isEmpty);
  });
}
