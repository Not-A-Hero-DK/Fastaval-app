import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/services/local_storage.service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

class SettingsController extends GetxController {
  final LocalStorageService storageService = LocalStorageService();
  final language = 'en'.obs;
  final kLangKey = 'LANG_KEY';
  BuildContext? appContext;

  void updateLanguage(String name) {
    storageService.setString(kLangKey, name);
    language(name);
    Get.updateLocale(Locale(name));
    if (appContext != null) {
      appContext!.setLocale(Locale(name));
    }
  }

  Future<Locale> init() async {
    String foundLanguage = '';
    try {
      foundLanguage = await storageService
          .getString(kLangKey)
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // Fall back to the device language when preferences are unavailable.
    }
    final defaultLang =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'da'
            ? 'da'
            : 'en';
    language(
      foundLanguage == 'da' || foundLanguage == 'en'
          ? foundLanguage
          : defaultLang,
    );
    return Locale(language.value);
  }

  void setContext(BuildContext context) {
    appContext = context;
  }
}
