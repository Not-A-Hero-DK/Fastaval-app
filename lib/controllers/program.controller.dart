import 'dart:async';

import 'package:fastaval_app/helpers/formatting.dart';
import 'package:fastaval_app/models/activity_item.model.dart';
import 'package:fastaval_app/models/activity_run.model.dart';
import 'package:fastaval_app/services/activities.service.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:get/get.dart';

class ProgramController extends GetxController {
  ProgramController({
    ActivitiesService? activitiesService,
    ConfigService? config,
  })  : activitiesService = activitiesService ?? ActivitiesService(),
        config = config ?? ConfigService.instance;

  final ActivitiesService activitiesService;
  final ConfigService config;
  Worker? _configWorker;
  int _generation = 0;
  String? _catalogApi;
  final _pendingFavoriteToggles = <int>{};
  bool _favoritesLoaded = false;

  RxMap activities = {}.obs;
  RxMap runs = {}.obs;
  RxList favorites = [].obs;
  RxMap activityItemForDay = {}.obs;
  RxMap activityRunForDay = {}.obs;
  RxList<String> eventDates = <String>[].obs;
  final loadingDays = <String>{}.obs;
  final failedDays = <String>{}.obs;

  Future<void> init() async {
    _configWorker ??= everAll([config.snapshot, config.isRefreshing], (_) {
      if (!config.isRefreshing.value) unawaited(refresh());
    });
    await Future.wait([getFavoritesFromStorage(), refresh()]);
  }

  Future<void> refresh() async {
    final dates = config.getDates();
    final api = config.getRemoteConfig('API');
    if (dates.join(',') != eventDates.join(',') || _catalogApi != api) {
      _catalogApi = api;
      _generation++;
      loadingDays.clear();
      failedDays.clear();
      activities.clear();
      runs.clear();
      activityItemForDay.clear();
      activityRunForDay.clear();
      eventDates.assignAll(dates);
    }
    await Future.wait(dates.map(addDayToList));
  }

  Future<void> addDayToList(String day) async {
    if (!eventDates.contains(day) || loadingDays.contains(day)) return;
    if (!config.apiAvailable.value) {
      failedDays.add(day);
      return;
    }
    final generation = _generation;
    final apiGeneration = config.apiGeneration.value;
    loadingDays.add(day);
    failedDays.remove(day);
    try {
      final list = await activitiesService
          .getDay(day)
          .timeout(const Duration(seconds: 15));
      if (generation != _generation ||
          !config.apiAvailable.value ||
          apiGeneration != config.apiGeneration.value) return;
      final runlist = <ActivityRun>[];
      final dayActivities = <int, ActivityItem>{};
      final dayRuns = <int, ActivityRun>{};
      for (final activity in list) {
        if (activity.type == 'system') continue;
        for (final run in activity.runs) {
          if (formatTimestampToDateTime(
                run.start,
              ).toString().substring(0, 10) ==
              day) {
            dayActivities[activity.id] = activity;
            dayRuns[run.id] = run;
            runlist.add(run);
          }
        }
      }
      // Replace the previous day's runs rather than retaining withdrawn entries.
      final previous =
          (activityRunForDay[day] as List?)?.whereType<ActivityRun>();
      if (previous != null) {
        for (final run in previous) {
          runs.remove(run.id);
        }
      }
      activities.addAll(dayActivities);
      runs.addAll(dayRuns);
      activityItemForDay[day] = list;
      activityRunForDay[day] = runlist
        ..sort((a, b) => a.start.compareTo(b.start));
    } catch (_) {
      if (generation == _generation) failedDays.add(day);
    } finally {
      if (generation == _generation) loadingDays.remove(day);
    }
  }

  Future<void> getFavoritesFromStorage() async {
    try {
      final values = await activitiesService.retrieveFavorites().timeout(
            const Duration(seconds: 2),
          );
      final loaded = values.whereType<int>().toSet();
      for (final id in _pendingFavoriteToggles) {
        if (!loaded.remove(id)) loaded.add(id);
      }
      favorites.assignAll(loaded);
      _favoritesLoaded = true;
    } catch (_) {
      // A broken local preference must not prevent the guest shell from opening.
    } finally {
      if (_favoritesLoaded && _pendingFavoriteToggles.isNotEmpty) {
        _pendingFavoriteToggles.clear();
        activitiesService.storeFavorites(favorites.toList());
      }
    }
  }

  void toggleFavorite(int id) {
    favorites.contains(id) ? favorites.remove(id) : favorites.add(id);
    if (_favoritesLoaded) {
      activitiesService.storeFavorites(favorites.toList());
    } else if (!_pendingFavoriteToggles.remove(id)) {
      _pendingFavoriteToggles.add(id);
    }
  }

  @override
  void onClose() {
    _configWorker?.dispose();
    super.onClose();
  }
}
