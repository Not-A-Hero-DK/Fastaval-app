import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/boardgame.controller.dart';
import 'package:fastaval_app/controllers/notification.controller.dart';
import 'package:fastaval_app/models/user.model.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:fastaval_app/services/user.service.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppController extends GetxController {
  AppController({
    ConfigService? config,
    Future<User> Function(
      String id,
      String password, {
      required String endpoint,
    })?
    fetchUserForEndpoint,
  }) : config = config ?? ConfigService.instance,
       _fetchUser = fetchUserForEndpoint ?? fetchUser;
  final Future<User> Function(
    String id,
    String password, {
    required String endpoint,
  })
  _fetchUser;
  final ConfigService config;
  Worker? _apiWorker;
  int _sessionGeneration = 0;
  int? _verifiedApiGeneration;
  String? _verifiedApi;

  int get sessionGeneration => _sessionGeneration;

  String? get sessionApi {
    if (!config.apiAvailable.value ||
        !loggedIn.value ||
        _verifiedApiGeneration != config.apiGeneration.value)
      return null;
    return _verifiedApi;
  }

  bool isCurrentSession(int generation, String api) =>
      generation == _sessionGeneration && sessionApi == api;

  @override
  void onInit() {
    super.onInit();
    _apiWorker = ever(config.apiGeneration, (_) => _clearSession());
  }

  @override
  void onClose() {
    _apiWorker?.dispose();
    super.onClose();
  }

  void _clearSession() {
    _sessionGeneration++;
    _verifiedApiGeneration = null;
    _verifiedApi = null;
    user = User();
    loggedIn(false);
    fetchingUser(false);
    if (Get.isRegistered<BoardGameController>()) {
      Get.find<BoardGameController>().clearPrivateRankings();
    }
    if (Get.isRegistered<NotificationController>()) {
      Get.find<NotificationController>().clearPrivateNotifications();
    }
  }

  void _verified(User verified, String endpoint, int generation) {
    _verifiedApi = endpoint;
    _verifiedApiGeneration = generation;
    updateUser(verified);
    updateLoggedIn(true);
  }

  bool _currentAttempt(int generation, int apiGeneration, String endpoint) =>
      generation == _sessionGeneration &&
      config.apiAvailable.value &&
      config.apiGeneration.value == apiGeneration &&
      config.requireApi() == endpoint;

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
    if (!config.apiAvailable.value) return;
    final endpoint = config.requireApi();
    final apiGeneration = config.apiGeneration.value;
    final generation = _sessionGeneration;
    try {
      final stored = await UserService()
          .getUserFromStorage(endpoint)
          .timeout(const Duration(seconds: 2));
      if (_sessionChanged ||
          stored == null ||
          !_currentAttempt(generation, apiGeneration, endpoint))
        return;
      final verified = await _fetchUser(
        stored.id.toString(),
        stored.password,
        endpoint: endpoint,
      );
      if (_sessionChanged ||
          !_currentAttempt(generation, apiGeneration, endpoint))
        return;
      verified.password = stored.password;
      _verified(verified, endpoint, apiGeneration);
    } catch (_) {
      // Missing network or malformed local session data leaves guest navigation
      // available. Do not delete the saved session on an unverified error.
    }
  }

  Future<void> updateUserProfile() async {
    final endpoint = sessionApi;
    if (endpoint == null || user.id == 0) return;
    final generation = _sessionGeneration;
    final password = user.password;

    fetchingUser(true);
    try {
      User newUser = await _fetchUser(
        user.id.toString(),
        password,
        endpoint: endpoint,
      );
      if (!isCurrentSession(generation, endpoint)) return;
      newUser.password = password;

      await UserService().setUser(newUser, endpoint);
      if (isCurrentSession(generation, endpoint)) updateUser(newUser);
    } catch (e) {
      // If fetching the user fails (e.g. invalid stored credentials), logout
      // and prevent the exception from bubbling up during app init.
      if (isCurrentSession(generation, endpoint)) logout();
      return;
    } finally {
      if (generation == _sessionGeneration) fetchingUser(false);
    }
  }

  Future<void> login(String id, String password) async {
    _sessionChanged = true;
    if (!config.apiAvailable.value) return;
    _clearSession();
    final endpoint = config.requireApi();
    final apiGeneration = config.apiGeneration.value;
    final generation = _sessionGeneration;
    try {
      User newUser = await _fetchUser(id, password, endpoint: endpoint);
      if (!_currentAttempt(generation, apiGeneration, endpoint)) return;
      newUser.password = password;
      _verified(newUser, endpoint, apiGeneration);
      await UserService().setUser(newUser, endpoint);
      if (!isCurrentSession(generation, endpoint)) return;
      await UserService().registerToInfosys(newUser);
      if (!isCurrentSession(generation, endpoint)) return;
      updateNavIndex(0);
      Get.find<BoardGameController>().fetchAndSetInitialRankings();
    } catch (error) {
      if (_currentAttempt(generation, apiGeneration, endpoint)) {
        Fluttertoast.showToast(msg: tr('error.login'));
      }
    }
  }

  void logout() {
    _sessionChanged = true;
    _clearSession();
    UserService().removeUser();
    updateNavIndex(0);
    Fluttertoast.showToast(msg: tr('logout.message'));
  }
}
