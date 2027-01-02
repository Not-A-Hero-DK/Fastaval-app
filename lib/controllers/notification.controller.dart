import 'dart:convert';

import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/models/notification.model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class NotificationController extends GetxController {
  RxList notificationList = [].obs;
  RxInt notificationsOnLastClear = 0.obs;
  RxBool notificationsWaiting = false.obs;
  RxInt notificationListUpdatedAt = 0.obs;
  final appController = Get.find<AppController>();

  Future<void> init() async {
    if (appController.loggedIn.value) {
      getNotifications();
    }

    appController.loggedIn.listen((loggedIn) {
      if (loggedIn) {
        getNotifications();
      }
    });
  }

  void clearPrivateNotifications() {
    notificationList.clear();
    notificationsOnLastClear.value = 0;
    notificationsWaiting.value = false;
  }

  void getNotificationsAndSetWaiting() => _loadNotifications(waiting: true);

  void getNotifications() => _loadNotifications();

  Future<void> _loadNotifications({bool waiting = false}) async {
    final endpoint = appController.sessionApi;
    final generation = appController.sessionGeneration;
    if (endpoint == null) return;
    final items = await _fetchNotifications(endpoint);
    if (!appController.isCurrentSession(generation, endpoint)) return;
    _updateNotificationList(items);
    if (waiting && items.isNotEmpty) setNotificationWaiting();
  }

  void setNotificationWaiting() {
    notificationsWaiting(true);
  }

  void clearNotificationsWaiting() {
    notificationsOnLastClear(notificationList.length);
    notificationsWaiting(false);
  }

  void _updateNotificationList(List<InfosysNotification> notifications) {
    notificationList(notifications);
    notificationListUpdatedAt(
      (DateTime.now().millisecondsSinceEpoch / 1000).round(),
    );
  }

  Future<List<InfosysNotification>> _fetchNotifications(String endpoint) async {
    if (appController.user.id <= 0) {
      return [];
    }

    try {
      var response = await http
          .get(
            Uri.parse(
              '$endpoint/messages/${appController.user.id}?pass=${appController.user.password}',
            ),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return (jsonDecode(response.body) as List)
            .map((item) => InfosysNotification.fromJson(item))
            .toList();
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }
}
