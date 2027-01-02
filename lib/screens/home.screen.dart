import 'dart:async';

import 'package:badges/badges.dart' as badges;
import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/controllers/notification.controller.dart';
import 'package:fastaval_app/core/theme/guest_palette.dart';
import 'package:fastaval_app/widgets/guest/guest_components.dart';
import 'package:fastaval_app/screens/favorites.screen.dart';
import 'package:fastaval_app/screens/info.screen.dart';
import 'package:fastaval_app/screens/login.screen.dart';
import 'package:fastaval_app/screens/more.screen.dart';
import 'package:fastaval_app/screens/notifications.screen.dart';
import 'package:fastaval_app/screens/profile.screen.dart';
import 'package:fastaval_app/screens/program.screen.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final appCtrl = Get.find<AppController>();
  final notificationCtrl = Get.find<NotificationController>();
  StreamSubscription<RemoteMessage>? _openedMessage;
  StreamSubscription<RemoteMessage>? _foregroundMessage;
  Worker? _messagingWorker;

  @override
  void initState() {
    super.initState();
    final config = ConfigService.instance;
    _messagingWorker = ever(config.apiAvailable, (available) {
      if (available) _subscribeMessaging();
    });
    if (config.apiAvailable.value) _subscribeMessaging();
  }

  void _subscribeMessaging() {
    if (_openedMessage != null || _foregroundMessage != null) return;
    try {
      _openedMessage = FirebaseMessaging.onMessageOpenedApp.listen((
        RemoteMessage message,
      ) {
        if (message.notification != null && appCtrl.loggedIn.value) {
          notificationCtrl.getNotifications();
          notificationCtrl.clearNotificationsWaiting();
          Get.to(
            () => NotificationsScreen(),
            transition: Transition.rightToLeft,
          );
        }
      });

      _foregroundMessage = FirebaseMessaging.onMessage.listen((
        RemoteMessage message,
      ) {
        if (message.notification != null && appCtrl.loggedIn.value) {
          HapticFeedback.vibrate();
          notificationCtrl.getNotificationsAndSetWaiting();
        }
      });
    } catch (_) {
      // Messaging may be unsupported or unavailable before Firebase is ready.
    }
  }

  @override
  void dispose() {
    _messagingWorker?.dispose();
    _openedMessage?.cancel();
    _foregroundMessage?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = GuestPalette.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: p.bar,
        statusBarIconBrightness: p.dark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: p.bar,
        systemNavigationBarIconBrightness:
            p.dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: p.bar,
        body: SafeArea(
          bottom: false,
          child: Obx(() => _screens()[appCtrl.navIndex.value]),
        ),
        bottomNavigationBar: Obx(
          () => GuestNavigationBar(
            items: bottomNavItems(),
            current: appCtrl.navIndex.value,
            unreadLabel: notificationCtrl.notificationsWaiting.value &&
                    notificationCtrl.notificationList.isNotEmpty
                ? tr('guest.unreadNotifications')
                : null,
            onTap: onNavClick,
          ),
        ),
      ),
    );
  }

  void onNavClick(int index) {
    HapticFeedback.selectionClick();
    appCtrl.updateNavIndex(index);
  }

  List<BottomNavigationBarItem> bottomNavItems() => [
        appCtrl.loggedIn.value == true
            ? BottomNavigationBarItem(
                activeIcon: Icon(Icons.person),
                icon: Icon(Icons.person_outline),
                label: tr('bottomNavigation.profil'),
              )
            : BottomNavigationBarItem(
                activeIcon: Icon(CupertinoIcons.square_arrow_right_fill),
                icon: Icon(CupertinoIcons.square_arrow_right),
                label: tr('bottomNavigation.login'),
              ),
        BottomNavigationBarItem(
          activeIcon: Icon(Icons.info),
          icon: Icon(Icons.info_outline),
          label: tr('bottomNavigation.information'),
        ),
        BottomNavigationBarItem(
          activeIcon: Icon(Icons.calendar_month),
          icon: Icon(Icons.calendar_month_outlined),
          label: tr('bottomNavigation.program'),
        ),
        BottomNavigationBarItem(
          activeIcon: Icon(CupertinoIcons.heart_fill),
          icon: Icon(CupertinoIcons.heart),
          label: tr('bottomNavigation.favorites'),
        ),
        BottomNavigationBarItem(
          activeIcon: badges.Badge(
            showBadge: notificationCtrl.notificationsWaiting.value &&
                notificationCtrl.notificationList.isNotEmpty,
            position: badges.BadgePosition.topEnd(top: -2, end: -2),
            child: Icon(CupertinoIcons.ellipsis_circle_fill),
          ),
          icon: badges.Badge(
            showBadge: notificationCtrl.notificationsWaiting.value &&
                notificationCtrl.notificationList.isNotEmpty,
            position: badges.BadgePosition.topEnd(top: -2, end: -2),
            child: Icon(CupertinoIcons.ellipsis_circle),
          ),
          label: tr('bottomNavigation.more'),
        ),
      ];

  List<Widget> _screens() => [
        appCtrl.loggedIn.value == true ? ProfileScreen() : LoginScreen(),
        InfoScreen(),
        ProgramScreen(),
        FavoritesScreen(),
        MoreScreen(),
      ];
}
