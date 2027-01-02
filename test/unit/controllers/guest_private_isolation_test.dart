import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/controllers/boardgame.controller.dart';
import 'package:fastaval_app/models/sleep.model.dart';
import 'package:fastaval_app/models/user.model.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:fastaval_app/services/user.service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/guest_config_test.dart' show MemoryStorage, fixture, now;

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
      await HttpOverrides.runZoned(
        () async {
          await app.init();
          await boardgames.fetchAndSetInitialRankings();
          await boardgames.sendBoardgameRankings(0, '');
          expect(app.loggedIn.value, isFalse);
          expect(boardgames.rankingsReady.value, isFalse);
        },
        createHttpClient: (_) {
          requests++;
          throw StateError('Unexpected network request');
        },
      );
      expect(requests, 0);
      Get.reset();
    },
  );
  test(
    'changed API invalidates verified private session and rejects old in-flight result',
    () async {
      var data = fixture();
      final config = ConfigService(
        storage: MemoryStorage(),
        fetch: () async => data,
        now: () => now,
      );
      await config.initConfig();
      final user = User(
        id: 123,
        name: 'Test participant',
        password: 'test-only',
        sleep: Sleep(id: 1, access: 1, mattress: 0, areaName: '', areaId: ''),
      );
      SharedPreferences.setMockInitialValues({
        UserService.kUserKey: jsonEncode({
          ...user.toJson(),
          'apiEndpoint': config.requireApi(),
        }),
      });
      final endpoints = <String>[];
      final pending = Completer<User>();
      final app = Get.put(
        AppController(
          config: config,
          fetchUserForEndpoint: (id, password, {required endpoint}) async {
            endpoints.add(endpoint);
            if (endpoints.length == 1) return user;
            return pending.future;
          },
        ),
      );
      final boardgames = Get.put(BoardGameController());
      await app.init();
      expect(app.loggedIn.value, isTrue);
      expect(app.sessionApi, 'https://example.invalid/api');
      boardgames.rankingsReady.value = true;
      final update = app.updateUserProfile();
      data = fixture()..['api'] = 'https://other.invalid/api';
      await config.refresh();
      pending.complete(User(id: 123, name: 'Late result'));
      await update;
      await Future<void>.delayed(Duration.zero);
      expect(app.loggedIn.value, isFalse);
      expect(app.sessionApi, isNull);
      expect(app.user.id, 0);
      expect(boardgames.rankingsReady.value, isFalse);
      await app
          .init(); // Stored credentials for another endpoint cannot be replayed.
      expect(endpoints, [
        'https://example.invalid/api',
        'https://example.invalid/api',
      ]);
      Get.reset();
    },
  );
  test('unbound legacy credentials cannot be replayed even to default API',
      () async {
    final config = ConfigService(
      storage: MemoryStorage(),
      fetch: () async => fixture()..['api'] = 'https://infosys.fastaval.dk/api',
      now: () => now,
    );
    await config.initConfig();
    SharedPreferences.setMockInitialValues({
      UserService.kUserKey: jsonEncode(User(
        id: 123,
        name: 'Test participant',
        password: 'test-only',
        sleep: Sleep(id: 1, access: 1, mattress: 0, areaName: '', areaId: ''),
      ).toJson()),
    });
    var calls = 0;
    final app = Get.put(AppController(
      config: config,
      fetchUserForEndpoint: (id, password, {required endpoint}) async {
        calls++;
        return User(id: 123);
      },
    ));
    await app.init();
    expect(calls, 0);
    expect(app.loggedIn.value, isFalse);
    Get.reset();
  });
}
