import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/controllers/program.controller.dart';
import 'package:fastaval_app/core/theme/app_colors.dart';
import 'package:fastaval_app/core/theme/app_decorations.dart';
import 'package:fastaval_app/core/theme/app_text_styles.dart';
import 'package:fastaval_app/helpers/collections.dart';
import 'package:fastaval_app/helpers/formatting.dart';
import 'package:fastaval_app/models/activity_item.model.dart';
import 'package:fastaval_app/models/activity_run.model.dart';
import 'package:fastaval_app/widgets/widgets.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fastaval_app/widgets/guest/activity_detail.dart';
import 'package:get/get.dart';

class FavoritesScreen extends StatelessWidget {
  final programCtrl = Get.find<ProgramController>();
  final appCtrl = Get.find<AppController>();

  @override
  Widget build(context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        toolbarHeight: 40,
        centerTitle: true,
        titleTextStyle: AppTextStyles.appBarTitle,
        title: Text(tr('screenTitle.favorites')),
      ),
      body: Container(
        height: double.infinity,
        decoration: AppDecorations.backgroundImage,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              SizedBox(height: 12),
              Obx(
                () => textAndIconCard(
                  tr('favorites.yourFavorites'),
                  Icons.favorite,
                  buildFavorites(),
                ),
              ),
              SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildFavorites() {
    var sortedFavorites = programCtrl.favorites
        .map((id) => programCtrl.runs[id])
        .whereType<ActivityRun>()
        .where(
          (run) => programCtrl.activities[run.activity] is ActivityItem,
        )
        .toList()
      ..sort((a, b) => a.start - b.start);

    return sortedFavorites.isNotEmpty
        ? Column(
            children: [
              SizedBox(height: 8),
              ListView.separated(
                physics: NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: sortedFavorites.length,
                separatorBuilder: (context, int index) => SizedBox(height: 0),
                itemBuilder: (buildContext, index) =>
                    favoriteItem(sortedFavorites[index]),
              ),
              SizedBox(height: 8),
            ],
          )
        : Padding(
            child: Text(
              tr(
                programCtrl.favorites.isEmpty
                    ? 'favorites.noFavorites'
                    : 'guest.favoritesUnavailable',
              ),
              style: AppTextStyles.normal,
            ),
            padding: EdgeInsets.fromLTRB(16, 48, 16, 48),
          );
  }

  Widget favoriteItem(ActivityRun run) {
    ActivityItem activity = programCtrl.activities[run.activity];
    var title = guestActivityTitle(activity, Get.locale?.languageCode ?? 'en');
    var activityType = tr('activityType.${activity.type}');
    var expired = DateTime.now().isAfter(
      DateTime.fromMillisecondsSinceEpoch(run.stop * 1000),
    );

    return InkWell(
      onTap: () => openGuestActivity(Get.context!, programCtrl, activity, run),
      child: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.75),
              blurRadius: 4,
              offset: Offset(0, 4),
            ),
          ],
          color: expired == true
              ? Color(0xFFD4E9EC)
              : getActivityColor(activity.type),
          borderRadius: BorderRadius.circular(15),
        ),
        margin: EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "${formatDay(run.start)} ${formatTime(run.start)}-${formatTime(run.stop)}",
                          style: TextStyle(
                            fontSize: 16,
                            color: expired ? Colors.black26 : Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            "$activityType @ ${run.localeName}",
                            style: expired
                                ? AppTextStyles.normalSubduedExpired
                                : AppTextStyles.normalSubdued,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: expired
                          ? AppTextStyles.normalDisabled
                          : AppTextStyles.normal,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(
                  CupertinoIcons.doc_text_viewfinder,
                  color: expired ? Colors.black26 : Colors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
