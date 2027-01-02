import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/controllers/program.controller.dart';
import 'package:fastaval_app/core/theme/guest_palette.dart';
import 'package:fastaval_app/helpers/formatting.dart';
import 'package:fastaval_app/models/activity_item.model.dart';
import 'package:fastaval_app/models/activity_run.model.dart';
import 'package:fastaval_app/screens/info.screen.dart';
import 'package:fastaval_app/screens/program.screen.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:fastaval_app/widgets/guest/activity_detail.dart';
import 'package:fastaval_app/widgets/guest/guest_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;

class _FixtureAssetLoader extends AssetLoader {
  const _FixtureAssetLoader(this.data);
  final Map<String, Map<String, dynamic>> data;
  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async =>
      data[locale.languageCode];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late final _FixtureAssetLoader loader;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    tz.initializeTimeZones();
    // Use real checked-in translations, but remove filesystem timing from
    // widget assertions. The production loader stays unchanged.
    loader = _FixtureAssetLoader({
      for (final locale in ['da', 'en'])
        locale: Map<String, dynamic>.from(jsonDecode(
            File('assets/translations/$locale.json').readAsStringSync()) as Map)
    });
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    Get.put(AppController());
  });
  tearDown(() => Get.reset());

  final start = DateTime.utc(2027, 3, 25, 13).millisecondsSinceEpoch ~/ 1000;
  final run = ActivityRun(
    id: 19,
    activity: 2,
    localeName: 'Mariagerfjord Gymnasium · Lokale til eksempel',
    start: start,
    linked: 0,
    length: 3.5,
    stop: start + 12600,
  );
  final activity = ActivityItem(
    id: 2,
    runs: [run],
    daTitle: 'Et meget langt eksempel på en rollespilsaktivitet',
    enTitle: 'An example with a long title',
    daText: '',
    daDescription: '',
    enText: 'An available English description',
    enDescription: '',
    author: '',
    price: 0,
    minPlayers: 4,
    maxPlayers: 5,
    type: 'rolle',
    playHours: 3.5,
    language: 'dansk',
    wpId: 0,
    canSignUp: 0,
  );

  final repeat = ActivityRun(
      id: 20,
      activity: activity.id,
      localeName: 'Mariagerfjord Gymnasium · Eksempellokale 2',
      start: start + 14400,
      linked: 0,
      length: 3.5,
      stop: start + 27000);
  final boardRun = ActivityRun(
      id: 21,
      activity: 3,
      localeName: 'Fællesområdet · Eksempel',
      start: start,
      linked: 0,
      length: 1.5,
      stop: start + 5400);
  final boardActivity = ActivityItem(
      id: 3,
      runs: [boardRun],
      daTitle: 'Et nyt brætspil',
      enTitle: 'A new board game',
      daText: '',
      daDescription: '',
      enText: '',
      enDescription: '',
      author: '',
      price: 0,
      minPlayers: 2,
      maxPlayers: 4,
      type: 'braet',
      playHours: 1.5,
      language: 'dansk+engelsk',
      wpId: 0,
      canSignUp: 0);
  ProgramController programme() {
    final controller = ProgramController();
    controller.eventDates.addAll(
        ['2027-03-24', '2027-03-25', '2027-03-26', '2027-03-27', '2027-03-28']);
    controller.activityRunForDay['2027-03-25'] = [run, boardRun, repeat];
    controller.activities[activity.id] = activity;
    controller.activities[boardActivity.id] = boardActivity;
    for (final item in [run, boardRun, repeat]) {
      controller.runs[item.id] = item;
    }
    return controller;
  }

  Future<void> openThursday(WidgetTester tester) async {
    await tester.tap(find.byType(Tab).at(1));
    await tester.pumpAndSettle();
  }

  // Recreate only the existing shell, using the actual navigation widget.
  Widget fixtureShell(Widget screen, Locale locale) {
    if (screen is! InfoScreen && screen is! ProgramScreen) return screen;
    final danish = locale.languageCode == 'da';
    return Scaffold(
        body: SafeArea(bottom: false, child: screen),
        bottomNavigationBar: GuestNavigationBar(items: [
          BottomNavigationBarItem(
              icon: const Icon(Icons.login),
              label: danish ? 'Log ind' : 'Log in'),
          const BottomNavigationBarItem(
              icon: Icon(Icons.info_outline),
              activeIcon: Icon(Icons.info),
              label: 'Info'),
          BottomNavigationBarItem(
              icon: const Icon(Icons.calendar_month_outlined),
              activeIcon: const Icon(Icons.calendar_month),
              label: danish ? 'Program' : 'Program'),
          BottomNavigationBarItem(
              icon: const Icon(Icons.favorite_border),
              label: danish ? 'Favoritter' : 'Favorites'),
          BottomNavigationBarItem(
              icon: const Icon(Icons.more_horiz),
              label: danish ? 'Mere' : 'More'),
        ], current: screen is InfoScreen ? 1 : 2, onTap: (_) {}));
  }

  Future<void> pump(
    WidgetTester tester,
    Widget screen,
    Locale locale,
    double width,
    double scale,
    Brightness brightness,
  ) async {
    await tester.binding.setSurfaceSize(Size(width, 800));
    tester.binding.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue();
    });
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('da'), Locale('en')],
        startLocale: locale,
        fallbackLocale: const Locale('en'),
        saveLocale: false,
        path: 'assets/translations',
        assetLoader: loader,
        child: Builder(
          builder: (context) => GetMaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: fixtureShell(screen, locale),
          ),
        ),
      ),
    );
    // EasyLocalization's delegates and MaterialLocalizations are asynchronous.
    // Pump for their completion, not just for the initial empty loading frame.
    for (var i = 0;
        i < 10 && find.byType(screen.runtimeType).evaluate().isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
    expect(find.byType(screen.runtimeType), findsOneWidget);
  }

  for (final (locale, width, scale, brightness) in [
    (const Locale('da'), 360.0, 1.0, Brightness.light),
    (const Locale('en'), 320.0, 2.0, Brightness.dark),
    (const Locale('da'), 320.0, 2.0, Brightness.light),
    (const Locale('en'), 360.0, 1.0, Brightness.dark),
  ]) {
    testWidgets(
      'Info renders with unavailable data $locale $width $scale $brightness',
      (tester) async {
        await pump(
          tester,
          const InfoScreen(
            content: GuestInfoContent(boxes: [], services: {}, stores: {}),
          ),
          locale,
          width,
          scale,
          brightness,
        );
        expect(
          find.text(
            locale.languageCode == 'da'
                ? 'Trivsel og tryghed'
                : 'Safety and wellbeing',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('00000000'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'Programme and activity detail wrap $locale $width $scale $brightness',
      (tester) async {
        final controller = programme();
        await pump(
          tester,
          ProgramScreen(controller: controller),
          locale,
          width,
          scale,
          brightness,
        );
        await openThursday(tester);
        final title =
            locale.languageCode == 'da' ? activity.daTitle : activity.enTitle;
        expect(find.text(title), findsWidgets);
        final occurrenceTime = find.text('14:00–17:30');
        expect(occurrenceTime, findsOneWidget);
        expect(tester.takeException(), isNull);
        // The same activity has two occurrences. At double text size a
        // long title may be taller than the visible list viewport; tapping
        // its geometric centre can hit the fixed navigation instead.
        // Scroll the unique time inside the first card into view and tap it.
        await tester.ensureVisible(occurrenceTime);
        await tester.pumpAndSettle();
        expect(occurrenceTime.hitTestable(), findsOneWidget);
        await tester.tap(occurrenceTime.hitTestable());
        await tester.pumpAndSettle();
        expect(find.byType(GuestActivityScreen), findsOneWidget);
        expect(
          tester
              .widget<GuestActivityScreen>(find.byType(GuestActivityScreen))
              .run
              .id,
          run.id,
        );
        expect(find.text(title), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text('An available English description'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('An available English description'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Programme empty dates are distinct from a failed day', (
    tester,
  ) async {
    final controller = ProgramController(config: ConfigService());
    controller.config.status.value = GuestInfoStatus.fresh;
    await pump(
      tester,
      ProgramScreen(controller: controller),
      const Locale('en'),
      360,
      1,
      Brightness.light,
    );
    expect(find.text('The programme is not yet available.'), findsOneWidget);
    controller.activityRunForDay['2027-03-25'] = [];
    controller.eventDates.add('2027-03-25');
    await tester.pumpAndSettle();
    expect(find.text('There are no activities on this day.'), findsOneWidget);
    controller.failedDays.add('2027-03-25');
    await tester.pumpAndSettle();
    expect(find.text('Could not load the programme.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('Failed refresh keeps loaded schedule and visible stale status', (
    tester,
  ) async {
    final controller = programme();
    controller.config.status.value = GuestInfoStatus.fresh;
    await pump(tester, ProgramScreen(controller: controller),
        const Locale('en'), 320, 2, Brightness.dark);
    await openThursday(tester);
    controller.failedDays.add('2027-03-25');
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Showing the last loaded activities. The programme may have changed.'),
        findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(activity.enTitle), 200,
        scrollable: find
            .byWidgetPredicate((widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down)
            .last);
    expect(find.text(activity.enTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Favourite action updates that occurrence, not the activity', (
    tester,
  ) async {
    final controller = programme();
    await pump(
      tester,
      ProgramScreen(controller: controller),
      const Locale('en'),
      360,
      1,
      Brightness.light,
    );
    await openThursday(tester);
    final button = find.byWidgetPredicate(
        (widget) => widget is GuestFavoriteButton && widget.run.id == run.id);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(controller.favorites, [run.id]);
    expect(controller.favorites.contains(repeat.id), isFalse);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(controller.favorites, isEmpty);
  });

  testWidgets(
      'Guest navigation preserves all five destinations at 320 dp and double text size',
      (tester) async {
    int? selected;
    await pump(
        tester,
        Scaffold(
            body: Center(child: Text('Content')),
            bottomNavigationBar: GuestNavigationBar(items: const [
              BottomNavigationBarItem(
                  icon: Icon(Icons.login), label: 'Log ind'),
              BottomNavigationBarItem(icon: Icon(Icons.info), label: 'Info'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.event), label: 'Program'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.favorite), label: 'Favoritter'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.more_horiz), label: 'Mere')
            ], current: 1, onTap: (value) => selected = value)),
        const Locale('da'),
        320,
        2,
        Brightness.dark);
    for (final name in ['Log ind', 'Info', 'Program', 'Favoritter', 'Mere']) {
      expect(find.text(name), findsOneWidget);
    }
    await tester.tap(find.text('Program'));
    expect(selected, 2);
    expect(tester.takeException(), isNull);
  });

  test('Copenhagen event time is independent of handset timezone', () {
    expect(formatTimestampToDateTime(start).hour, 14);
    final summer = DateTime.utc(2027, 6, 1, 9).millisecondsSinceEpoch ~/ 1000;
    expect(formatTimestampToDateTime(summer).hour, 11);
    final midnight =
        DateTime.utc(2027, 3, 24, 23, 30).millisecondsSinceEpoch ~/ 1000;
    final eventTime = formatTimestampToDateTime(midnight);
    expect((eventTime.day, eventTime.hour, eventTime.minute), (25, 0, 30));
  });
  test('Guest palette retains approved light/dark tokens', () {
    const light = GuestPalette(dark: false);
    const dark = GuestPalette(dark: true);
    expect(light.canvas, const Color(0xFFF5DEBE));
    expect(light.mastheadMuted, const Color(0xFF513824));
    expect(dark.canvas, const Color(0xFF101D2A));
    expect(dark.card, const Color(0xFF192B3B));
    double contrast(Color first, Color second) {
      final a = first.computeLuminance();
      final b = second.computeLuminance();
      return a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
    }

    for (final p in [light, dark]) {
      for (final (first, second) in [
        (p.ink, p.canvas),
        (p.muted, p.card),
        (p.mastheadMuted, p.bar),
        (p.accent, p.card),
        (p.actionInk, p.selected),
        (p.safetyInk, p.safety),
        (p.safetyActionInk, p.safetyAction)
      ]) {
        expect(contrast(first, second), greaterThanOrEqualTo(4.5));
      }
    }
  });
}
