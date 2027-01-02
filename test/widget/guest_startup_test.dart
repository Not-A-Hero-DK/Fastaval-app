import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/controllers/boardgame.controller.dart';
import 'package:fastaval_app/controllers/notification.controller.dart';
import 'package:fastaval_app/controllers/program.controller.dart';
import 'package:fastaval_app/controllers/settings.controller.dart';
import 'package:fastaval_app/core/theme/app_theme.dart';
import 'package:fastaval_app/screens/home.screen.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FixtureAssetLoader extends AssetLoader {
  const FixtureAssetLoader(this.data);
  final Map<String, Map<String, dynamic>> data;
  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async =>
      data[locale.languageCode];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final FixtureAssetLoader loader;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    loader = FixtureAssetLoader({
      for (final locale in ['da', 'en'])
        locale: Map<String, dynamic>.from(jsonDecode(
                File('assets/translations/$locale.json').readAsStringSync())
            as Map),
    });
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    Get.put(SettingsController());
    Get.put(AppController());
    Get.put(BoardGameController());
    Get.put(ProgramController());
    Get.put(NotificationController());
    ConfigService.instance.snapshot.value = null;
    ConfigService.instance.status.value = GuestInfoStatus.unavailable;
  });

  tearDown(() async {
    Get.reset();
  });

  for (final locale in ['da', 'en']) {
    for (final (width, scale) in [(360.0, 1.0), (320.0, 2.0)]) {
      testWidgets(
          '$locale guest shell renders offline at $width / $scale with practical information and retry',
          (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(EasyLocalization(
          supportedLocales: const [Locale('da'), Locale('en')],
          startLocale: Locale(locale),
          fallbackLocale: const Locale('en'),
          path: 'assets/translations',
          assetLoader: loader,
          saveLocale: false,
          useOnlyLangCode: true,
          child: Builder(
              builder: (context) => GetMaterialApp(
                    localizationsDelegates: context.localizationDelegates,
                    supportedLocales: context.supportedLocales,
                    locale: context.locale,
                    theme: AppTheme.lightTheme,
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(scale)),
                      child: child!,
                    ),
                    home: const HomeScreen(),
                  )),
        ));
        await tester.pumpAndSettle();
        expect(
            find.text(locale == 'da'
                ? 'De aktuelle oplysninger om Fastaval er ikke tilgængelige.'
                : 'Current festival information is unavailable.'),
            findsOneWidget);
        expect(find.text(locale == 'da' ? 'Prøv igen' : 'Try again'),
            findsOneWidget);
        expect(
            find.text(locale == 'da'
                ? 'Officiel hjemmeside (fastaval.dk)'
                : 'Official website (fastaval.dk)'),
            findsOneWidget);
        expect(find.text('guest.safetyUnavailable'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Program').last);
        await tester.pumpAndSettle();
        expect(
            find.text(locale == 'da'
                ? 'Programmet er ikke tilgængeligt lige nu. Kontroller din forbindelse, og prøv igen.'
                : 'The programme is unavailable right now. Check your connection and try again.'),
            findsOneWidget);
        expect(find.text(locale == 'da' ? 'Prøv igen' : 'Try again'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
