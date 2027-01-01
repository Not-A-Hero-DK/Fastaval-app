import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/boardgame.controller.dart';
import 'package:fastaval_app/models/user.model.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:fastaval_app/services/user.service.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppController extends GetxController {
  final fetchingUser = false.obs;
  final loggedIn = false.obs;
  final navIndex = 1.obs;
  final userUpdateTime = 0.obs;
  final Rx<PackageInfo?> packageInfo = Rx<PackageInfo?>(null);
  User user = User();
  bool _sessionChanged = false;

  void updateLoggedIn(bool status) {
    loggedIn(status);
  }

  void updateNavIndex(int index) {
    navIndex(index);
  }

  void updateUser(User updatedUser) {
    user = updatedUser;
    userUpdateTime((DateTime.now().millisecondsSinceEpoch / 1000).round());
  }

  Future<void> fetchPackageInfo() async {
    try {
      packageInfo.value = await PackageInfo.fromPlatform().timeout(
        const Duration(seconds: 2),
      );
    } catch (e) {
      print('Failed to get package info: $e');
    }
  }

  Future<void> init() async {
    if (!ConfigService.instance.apiAvailable.value) return;
    try {
      final stored = await UserService().getUserFromStorage().timeout(
            const Duration(seconds: 2),
          );
      if (_sessionChanged || stored == null) return;
      final verified = await fetchUser(
        stored.id.toString(),
        stored.password,
        logoutOnFailure: false,
      );
      if (_sessionChanged) return;
      verified.password = stored.password;
      updateUser(verified);
      updateLoggedIn(true);
    } catch (_) {
      // Missing network or malformed local session data leaves guest navigation
      // available. Do not delete the saved session on an unverified error.
    }
  }

  Future<void> updateUserProfile() async {
    if (user.id == 0) return;

    fetchingUser(true);
    try {
      User newUser = await fetchUser(user.id.toString(), user.password);
      newUser.password = user.password;

      await UserService().setUser(newUser);
      updateUser(newUser);
    } catch (e) {
      // If fetching the user fails (e.g. invalid stored credentials), logout
      // and prevent the exception from bubbling up during app init.
      logout();
      return;
    } finally {
      fetchingUser(false);
    }
  }

  Future<void> login(String id, String password) async {
    _sessionChanged = true;
    if (!ConfigService.instance.apiAvailable.value) return;
    try {
      User newUser = await fetchUser(id, password);
      newUser.password = password;
      updateUser(newUser);
      updateLoggedIn(true);
      await UserService().setUser(newUser);
      await UserService().registerToInfosys(newUser);
      updateNavIndex(0);
      Get.find<BoardGameController>().fetchAndSetInitialRankings();
    } catch (error) {
      Fluttertoast.showToast(msg: tr('error.login'));
    }
  }

  void logout() {
    _sessionChanged = true;
    // Only attempt to access BoardGameController if it's been registered
    BoardGameController? boardCtrl;
    if (Get.isRegistered<BoardGameController>()) {
      boardCtrl = Get.find<BoardGameController>();
    }

    UserService().removeUser();
    user.id = 0;
    user.password = '';
    loggedIn(false);
    updateNavIndex(0);
    Fluttertoast.showToast(msg: tr('logout.message'));

    // If the controller exists, clear its selections. Otherwise skip.
    if (boardCtrl != null) {
      boardCtrl.rankingsReady.value = false;
      boardCtrl.availableBoardgames.clear();
      boardCtrl.chosenBoardgames.clear();
    }
  }
}
