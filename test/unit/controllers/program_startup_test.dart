import 'dart:async';
import 'dart:convert';

import 'package:fastaval_app/controllers/program.controller.dart';
import 'package:fastaval_app/models/activity_item.model.dart';
import 'package:fastaval_app/services/activities.service.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../services/guest_config_test.dart' show MemoryStorage, fixture, now;

class FakeActivities extends ActivitiesService {
  final calls = <String>[];
  final pending = <String, Completer<List<ActivityItem>>>{};

  @override
  Future<List<ActivityItem>> getDay(String day) {
    calls.add(day);
    final result = Completer<List<ActivityItem>>();
    pending[day] = result;
    return result.future;
  }

  @override
  Future<List> retrieveFavorites() async => [12345];
}

void main() {
  setUp(() => Get.testMode = true);

  test(
      'dates load independently in parallel; failed day can recover without losing saved favourites',
      () async {
    final config = ConfigService(
        storage: MemoryStorage(), fetch: () async => fixture(), now: () => now);
    await config.initConfig();
    final service = FakeActivities();
    final program =
        ProgramController(config: config, activitiesService: service);
    final loading = program.init();
    expect(service.calls, ['2027-03-24', '2027-03-25']);
    expect(program.loadingDays, containsAll(service.calls));
    service.pending['2027-03-24']!.complete([]);
    service.pending['2027-03-25']!.completeError(StateError('offline'));
    await loading;
    expect(program.activityRunForDay['2027-03-24'], isEmpty);
    expect(program.failedDays, contains('2027-03-25'));
    expect(program.failedDays, hasLength(1));
    expect(program.favorites, [12345]);
    final retry = program.addDayToList('2027-03-25');
    service.pending['2027-03-25']!.complete([]);
    await retry;
    expect(program.failedDays, isEmpty);
    expect(program.activityRunForDay['2027-03-25'], isEmpty);
    expect(program.favorites, [12345]);
    program.onClose();
  });

  test('late result from replaced dates cannot populate new programme',
      () async {
    var data = fixture();
    final config = ConfigService(
        storage: MemoryStorage(), fetch: () async => data, now: () => now);
    await config.initConfig();
    final service = FakeActivities();
    final program =
        ProgramController(config: config, activitiesService: service);
    final first = program.init();
    final oldDay = service.pending['2027-03-24']!;
    final oldDay2 = service.pending['2027-03-25']!;
    data = fixture(dates: ['2027-03-26']);
    await config.refresh();
    final newDay = service.pending['2027-03-26']!;
    expect(program.eventDates, ['2027-03-26']);
    newDay.complete([]);
    oldDay.completeError(StateError('late error'));
    oldDay2.complete([]);
    await first;
    await Future<void>.delayed(Duration.zero);
    expect(program.failedDays, isEmpty);
    expect(program.activityRunForDay.keys, ['2027-03-26']);
    program.onClose();
  });
  test(
      'cached event dates remain visible offline without calling an unverified API',
      () async {
    final storage = MemoryStorage()..value = jsonEncode(fixture());
    final config = ConfigService(
        storage: storage,
        fetch: () async => throw StateError('offline'),
        now: () => now);
    await config.initConfig();
    final service = FakeActivities();
    final program =
        ProgramController(config: config, activitiesService: service);
    await program.init();
    expect(program.eventDates, ['2027-03-24', '2027-03-25']);
    expect(program.failedDays, hasLength(2));
    expect(service.calls, isEmpty);
    program.onClose();
  });
}
