import 'dart:io';

import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/controllers/boardgame.controller.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'guest startup makes no voting or profile network request without verified configuration',
      () async {
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    final app = Get.put(AppController());
    final boardgames = Get.put(BoardGameController());
    ConfigService.instance.apiAvailable.value = false;
    var requests = 0;
    await HttpOverrides.runZoned(() async {
      await app.init();
      await boardgames.fetchAndSetInitialRankings();
      await boardgames.sendBoardgameRankings(0, '');
      expect(app.loggedIn.value, isFalse);
      expect(boardgames.rankingsReady.value, isFalse);
    }, createHttpClient: (_) {
      requests++;
      throw StateError('Unexpected network request');
    });
    expect(requests, 0);
    Get.reset();
  });
}
