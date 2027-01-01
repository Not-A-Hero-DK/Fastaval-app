import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/controllers/boardgame.controller.dart';
import 'package:fastaval_app/controllers/notification.controller.dart';
import 'package:fastaval_app/controllers/program.controller.dart';
import 'package:fastaval_app/controllers/settings.controller.dart';
import 'package:fastaval_app/core/theme/app_colors.dart';
import 'package:fastaval_app/core/theme/app_theme.dart';
import 'package:fastaval_app/screens/home.screen.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:upgrader/upgrader.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  await EasyLocalization.ensureInitialized();
  await Get.put(SettingsController()).init();
  final app = Get.put(AppController());
  final boardgames = Get.put(BoardGameController());
  final program = Get.put(ProgramController());
  final notifications = Get.put(NotificationController());

  runApp(
    EasyLocalization(
      startLocale: Locale(Get.find<SettingsController>().language.value),
      supportedLocales: const [Locale('da'), Locale('en')],
      path: 'assets/translations',
      useOnlyLangCode: true,
      fallbackLocale: const Locale('en'),
      child: MyApp(),
    ),
  );
  // Render the guest shell before starting any remote or signed-in work.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    try {
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );
    } catch (_) {
      // Messaging is optional; a platform failure cannot block guest services.
    }
    unawaited(program.init());
    unawaited(app.fetchPackageInfo());
    unawaited(notifications.init());
    unawaited(_loadServices(app, boardgames));
  });
}

Future<void> _loadServices(
  AppController app,
  BoardGameController boardgames,
) async {
  await ConfigService.instance.initConfig();
  // Neither session restoration nor voting/notification traffic gates the UI.
  unawaited(boardgames.init());
  await app.init();
  if (app.loggedIn.value && !boardgames.rankingsReady.value) {
    await boardgames.fetchAndSetInitialRankings();
  }
}

class MyApp extends StatelessWidget {
  MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Setting the top bar in system to same color as app
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        systemNavigationBarColor: AppColors.primary,
        statusBarColor: AppColors.primary,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    // Setting app only portrait mode
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    Get.find<SettingsController>().setContext(context);

    return GetMaterialApp(
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: Locale(Get.find<SettingsController>().language.value),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: UpgradeAlert(child: const HomeScreen()),
    );
  }
}
