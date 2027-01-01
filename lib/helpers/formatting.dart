import 'package:easy_localization/easy_localization.dart';
import 'package:get/get.dart';
import 'package:timezone/timezone.dart' as tz;

String formatDay(int? time) => DateFormat.E(
      Get.locale?.languageCode == 'da' ? 'da' : 'en',
    ).format(formatTimestampToDateTime(time!)).capitalizeString();

String formatTime(int? time) =>
    DateFormat('HH:mm').format(formatTimestampToDateTime(time!));

DateTime formatTimestampToDateTime(int timeInUnixTime) =>
    tz.TZDateTime.fromMillisecondsSinceEpoch(
      tz.getLocation('Europe/Copenhagen'),
      timeInUnixTime * 1000,
    );

String getLanguage(String language) {
  switch (language) {
    case 'dansk':
      return tr('common.danish');
    case 'engelsk':
      return tr('common.english');
    case 'dansk+engelsk':
      return tr('common.danEng');
    default:
      return '';
  }
}

extension StringExtensions on String {
  String capitalizeString() => "${this[0].toUpperCase()}${substring(1)}";
}
