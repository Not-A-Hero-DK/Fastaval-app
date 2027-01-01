import 'package:fastaval_app/controllers/notification.controller.dart';
import 'package:fastaval_app/core/theme/app_colors.dart';
import 'package:fastaval_app/core/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

final notificationController = Get.find<NotificationController>();

Widget oneTextRow(String text) =>
    Text(text, style: AppTextStyles.normal, overflow: TextOverflow.ellipsis);

Widget menuCard(
  String title,
  IconData icon, [
  bool hasSubMenu = false,
  showBadge = false,
]) {
  return Card(
    surfaceTintColor: AppColors.background,
    color: AppColors.background,
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: Colors.black12, width: 1),
    ),
    elevation: 5,
    child: Column(
      children: [
        ListTile(
          trailing:
              hasSubMenu ? Icon(Icons.keyboard_arrow_right_outlined) : null,
          title: Row(
            children: [
              Icon(icon),
              Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, 0),
                child: Text(title, style: AppTextStyles.menuCardHeader),
              ),
              if (showBadge)
                Badge(
                  label: Text(
                    '${notificationController.notificationList.length - notificationController.notificationsOnLastClear.value}',
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget textAndIconCard(String title, IconData icon, content) {
  return Container(
    margin: EdgeInsets.fromLTRB(16, 8, 16, 0),
    decoration: BoxDecoration(
      color: Color.fromRGBO(255, 255, 255, 0.5),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.background, width: 1),
    ),
    child: Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 24, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTextStyles.cardHeader,
                overflow: TextOverflow.ellipsis,
              ),
              Icon(icon),
            ],
          ),
        ),
        content,
      ],
    ),
  );
}

Widget textAndTextCard(String title, String secondaryTitle, content) {
  return Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    decoration: BoxDecoration(
      color: Color.fromRGBO(255, 255, 255, 0.5),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.background, width: 1),
    ),
    child: Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTextStyles.cardHeader,
                overflow: TextOverflow.ellipsis,
              ),
              Text(secondaryTitle, style: AppTextStyles.normalSubdued),
            ],
          ),
        ),
        content,
      ],
    ),
  );
}

Widget textAndItemCard(String title, Widget secondaryTitle, content) {
  return Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    decoration: BoxDecoration(
      color: Color.fromRGBO(255, 255, 255, 0.5),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.background, width: 1),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTextStyles.cardHeader,
                overflow: TextOverflow.ellipsis,
              ),
              secondaryTitle,
            ],
          ),
        ),
        content,
      ],
    ),
  );
}

Widget textRowHeader(String text) => Row(
      mainAxisSize: MainAxisSize.max,
      children: [
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.normalBold,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

Widget twoTextRow(
  String textLeft,
  String textRight, {
  bool selectable = false,
  bool sidePadding = false,
}) {
  return Padding(
    padding: EdgeInsets.only(left: sidePadding ? 8 : 0),
    child: Row(
      children: <Widget>[
        Expanded(flex: 4, child: Text(textLeft, style: AppTextStyles.normal)),
        Expanded(
          flex: 6,
          child: selectable
              ? SelectableText(
                  textRight,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.normal,
                )
              : Text(
                  textRight,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.normal,
                ),
        ),
      ],
    ),
  );
}

Widget twoTextRowWithTapAction(String title, String link, Uri url) {
  return Row(
    children: <Widget>[
      Expanded(flex: 11, child: Text(title, style: AppTextStyles.normal)),
      Expanded(
        flex: 9,
        child: GestureDetector(
          onTap: () {
            canLaunchUrl(url).then(
              (allowed) => {
                if (allowed)
                  {launchUrl(url, mode: LaunchMode.externalApplication)},
              },
            );
          },
          child: Text(
            link,
            textAlign: TextAlign.right,
            style: AppTextStyles.normalClickable,
          ),
        ),
      ),
    ],
  );
}

PreferredSizeWidget commonAppBar({
  required String title,
  List<Widget>? actions,
}) {
  return AppBar(
    backgroundColor: AppColors.primary,
    foregroundColor: AppColors.onPrimary,
    toolbarHeight: 40,
    centerTitle: true,
    titleTextStyle: AppTextStyles.appBarTitle,
    systemOverlayStyle: SystemUiOverlayStyle(
      systemNavigationBarColor: AppColors.primary,
      statusBarColor: AppColors.primary,
      statusBarIconBrightness: Brightness.light,
    ),
    title: Text(title),
    actions: actions,
  );
}
