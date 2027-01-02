import 'dart:async';
import 'dart:convert';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/controllers/settings.controller.dart';
import 'package:fastaval_app/models/user.model.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import 'local_storage.service.dart';

final settingsController = Get.find<SettingsController>();
final appController = Get.find<AppController>();

class UserService {
  static String kUserKey = 'USER_KEY26';
  final LocalStorageService storageService = LocalStorageService();

  Future<User?> getUserFromStorage(String endpoint) async {
    String userString = await storageService.getString(kUserKey);
    if (userString == '') {
      return null;
    }
    try {
      final data = jsonDecode(userString) as Map<String, dynamic>;
      // Legacy records did not save their endpoint. Require an explicit sign-in
      // once rather than assume the origin and replay unknown credentials.
      final storedEndpoint = data['apiEndpoint'];
      if (storedEndpoint is! String || storedEndpoint != endpoint) return null;
      return User.fromJson(data);
    } catch (error) {
      return Future.error(error);
    }
  }

  Future<void> setUser(User user, String endpoint) async {
    String userString = jsonEncode({...user.toJson(), 'apiEndpoint': endpoint});
    await storageService.setString(kUserKey, userString);
  }

  void removeUser() {
    storageService.deleteString(kUserKey);
  }

  Future<void> registerToInfosys(User user) async {
    await registerAppToInfosys(user);
  }

  Future<void> registerAppToInfosys(User user) async {
    final endpoint = appController.sessionApi;
    final generation = appController.sessionGeneration;
    if (endpoint == null) return;
    await showDialog(
      context: Get.context!,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(tr('login.alert.title')),
          content: Text(tr('login.alert.description')),
          actions: <Widget>[
            TextButton(
              child: Text(tr('login.alert.dialogNo')),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              child: Text(tr('login.alert.dialogYes')),
              onPressed: () {
                if (appController.isCurrentSession(generation, endpoint)) {
                  sendFCMTokenToInfosys(user, endpoint, generation);
                }
                askForTrackingPermission(context);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}

Future<User> fetchUser(
  String userId,
  String password, {
  required String endpoint,
}) async {
  var response = await http
      .get(Uri.parse('$endpoint/v3/user/$userId?pass=$password'))
      .timeout(const Duration(seconds: 12));
  if (response.statusCode == 200) {
    return User.fromJson(jsonDecode(response.body));
  }
  throw Exception('Failed to load login');
}

Future<void> sendFCMTokenToInfosys(
  User user,
  String endpoint,
  int generation,
) async {
  if (!appController.isCurrentSession(generation, endpoint)) return;
  String token = await getDeviceToken();
  if (!appController.isCurrentSession(generation, endpoint)) return;
  final url = Uri.parse('$endpoint/user/${user.id}/register');

  var request = http.MultipartRequest('POST', url);
  request.fields['pass'] = user.password;
  request.fields['firebase_token'] = token;

  var response = await request.send();

  if (response.statusCode != 200) {
    throw Exception('Failed to register app with infosys');
  }
}

Future<String> getDeviceToken() async {
  FirebaseMessaging firebaseMessaging = FirebaseMessaging.instance;
  await firebaseMessaging.requestPermission(
    alert: true,
    announcement: true,
    badge: true,
    carPlay: false,
    criticalAlert: false,
    provisional: true,
    sound: true,
  );
  String? deviceToken = await firebaseMessaging.getToken();
  return (deviceToken == null) ? "" : deviceToken;
}

Future<void> askForTrackingPermission(BuildContext context) async {
  final TrackingStatus status =
      await AppTrackingTransparency.trackingAuthorizationStatus;
  if (status == TrackingStatus.notDetermined) {
    await showCustomTrackingDialog(context);
    await Future.delayed(Duration(milliseconds: 200));
    await AppTrackingTransparency.requestTrackingAuthorization();
  }
}

Future<dynamic> showCustomTrackingDialog(BuildContext context) async =>
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('login.permissionsWarning.title')),
        content: Text(tr('login.permissionsWarning.description')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('common.close')),
          ),
        ],
      ),
    );
