import 'package:fastaval_app/models/activity.model.dart';
import 'package:fastaval_app/models/activity_item.model.dart';
import 'package:fastaval_app/models/program.model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> activityJson() => {
      'aktivitet_id': 10,
      'afviklinger': [],
      'title_da': 'Dansk titel',
      'text_da': 'Dansk tekst',
      'description_da': 'Dansk beskrivelse',
      'title_en': 'English title',
      'text_en': 'English text',
      'description_en': 'English description',
      'author': 'Example',
      'price': 0,
      'min_player': 2,
      'max_player': 4,
      'gms': 1,
      'type': 'rolle',
      'play_hours': 1.5,
      'language': 'dansk+engelsk',
      'wp_id': 0,
      'can_sign_up': 1,
    };

void main() {
  for (final missingLocale in ['da', 'en']) {
    test(
      'Absent or null $missingLocale translations preserve the other locale',
      () {
        final json = activityJson()
          ..remove('title_$missingLocale')
          ..['text_$missingLocale'] = null
          ..remove('description_$missingLocale');
        final item = ActivityItem.fromJson(json);
        final legacy = Activity.fromJson(json);
        if (missingLocale == 'da') {
          expect([item.daTitle, item.daText, item.daDescription], ['', '', '']);
          expect([legacy.titleDa, legacy.textDa, legacy.descriptionDa],
              ['', '', '']);
          expect([item.enTitle, item.enText, item.enDescription],
              ['English title', 'English text', 'English description']);
          expect(legacy.titleEn, 'English title');
        } else {
          expect([item.enTitle, item.enText, item.enDescription], ['', '', '']);
          expect([legacy.titleEn, legacy.textEn, legacy.descriptionEn],
              ['', '', '']);
          expect([item.daTitle, item.daText, item.daDescription],
              ['Dansk titel', 'Dansk tekst', 'Dansk beskrivelse']);
          expect(legacy.titleDa, 'Dansk titel');
        }
        expect(item.playHours, 1.5);
        expect(legacy.playHours, 1.5);
      },
    );
  }

  test('Missing room name preserves the occurrence and exact duration', () {
    final json = activityJson()
      ..['afviklinger'] = [
        {
          'afvikling_id': 123,
          'aktivitet_id': 10,
          'lokale_id': null,
          'lokale_navn': null,
          'start': 1805990400,
          'linked': 0,
          'length': 1.5,
          'stop': 1805995800,
        },
      ];
    final run = ActivityItem.fromJson(json).runs.single;
    final session = Program.fromJson([json]).activities.single.sessions.single;
    expect(run.localeName, '');
    expect(run.localeId, isNull);
    expect(run.id, 123);
    expect(run.length, 1.5);
    expect(run.stop - run.start, 5400);
    expect(session.roomName, '');
    expect(session.roomId, isNull);
    expect(session.id, run.id);
    expect(session.activityId, run.activity);
    expect(session.length, run.length);
    expect(session.start, run.start);
    expect(session.stop, run.stop);
    expect(session.toJson()['lokale_id'], isNull);
    expect(session.toJson()['lokale_navn'], '');
  });

  test('Malformed non-string translation stays invalid', () {
    final json = activityJson()..['title_da'] = 42;
    expect(() => ActivityItem.fromJson(json), throwsA(isA<TypeError>()));
    expect(() => Activity.fromJson(json), throwsA(isA<TypeError>()));
  });
}
