import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/program.controller.dart';
import 'package:fastaval_app/core/theme/guest_palette.dart';
import 'package:fastaval_app/helpers/formatting.dart';
import 'package:fastaval_app/models/activity_item.model.dart';
import 'package:fastaval_app/models/activity_run.model.dart';
import 'package:fastaval_app/widgets/guest/activity_detail.dart';
import 'package:fastaval_app/widgets/guest/guest_components.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ProgramScreen extends StatelessWidget {
  ProgramScreen({super.key, ProgramController? controller})
      : programCtrl = controller ?? Get.find<ProgramController>();
  final ProgramController programCtrl;

  @override
  Widget build(BuildContext context) {
    final p = GuestPalette.of(context);
    return Theme(
      data: p.theme(context),
      child: Scaffold(
        backgroundColor: p.canvas,
        body: Obx(() {
          final days = programCtrl.eventDates.toList();
          return DefaultTabController(
            length: days.length,
            child: Column(
              children: [
                GuestMasthead(title: tr('screenTitle.program')),
                if (days.isEmpty)
                  Expanded(child: _message(p, tr('guest.programUnpublished')))
                else ...[
                  Material(
                    color: p.card,
                    child: TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      labelColor: p.ink,
                      unselectedLabelColor: p.muted,
                      indicatorColor: p.accent,
                      indicatorWeight: 3,
                      labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                      tabs: days.map((day) {
                        final date = DateTime.tryParse(day);
                        final label = date == null
                            ? day
                            : '${DateFormat.E(context.locale.languageCode).format(date)}\n${DateFormat('d/M').format(date)}';
                        return Tab(
                          height:
                              12 + MediaQuery.textScalerOf(context).scale(36),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(label, textAlign: TextAlign.center),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children:
                          days.map((date) => _day(context, p, date)).toList(),
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _day(BuildContext context, GuestPalette p, String date) => Obx(() {
        final runs = ((programCtrl.activityRunForDay[date] as List?) ??
                const [])
            .whereType<ActivityRun>()
            .where(
                (run) => programCtrl.activities[run.activity] is ActivityItem)
            .toList();
        if (programCtrl.loadingDays.contains(date) && runs.isEmpty)
          return Center(child: CircularProgressIndicator(color: p.accent));
        if (programCtrl.failedDays.contains(date))
          return _message(
            p,
            tr('guest.programFailed'),
            action: TextButton.icon(
              onPressed: () => programCtrl.addDayToList(date),
              icon: const Icon(Icons.refresh),
              label: Text(tr('guest.retry')),
            ),
          );
        if (runs.isEmpty) return _message(p, tr('guest.programEmpty'));
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: runs.length,
          itemBuilder: (context, index) {
            final run = runs[index];
            final activity =
                programCtrl.activities[run.activity] as ActivityItem;
            final firstAtTime =
                index == 0 || runs[index - 1].start != run.start;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (firstAtTime) ...[
                  if (index != 0) const SizedBox(height: 16),
                  GuestSectionHeading(formatTime(run.start)),
                  const SizedBox(height: 8),
                ],
                _scheduleCard(context, p, activity, run),
                const SizedBox(height: 8),
              ],
            );
          },
        );
      });

  Widget _scheduleCard(
    BuildContext context,
    GuestPalette p,
    ActivityItem activity,
    ActivityRun run,
  ) {
    final room = run.localeName.trim();
    final past = DateTime.now().millisecondsSinceEpoch >= run.stop * 1000;
    return Material(
      color: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.subtleOutline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: InkWell(
              onTap: () =>
                  openGuestActivity(context, programCtrl, activity, run),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${formatTime(run.start)}–${formatTime(run.stop)}',
                          style: TextStyle(
                            color: p.muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (past)
                          Text(
                            tr('guest.past'),
                            style: TextStyle(color: p.muted, fontSize: 13),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      guestActivityTitle(activity, context.locale.languageCode),
                      style: TextStyle(
                        color: p.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(
                          guestActivityIcon(activity.type),
                          color: p.accent,
                          size: 16,
                        ),
                        Text(
                          guestActivityType(activity),
                          style: TextStyle(
                            color: p.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (room.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.place_outlined, size: 16, color: p.muted),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              room,
                              style: TextStyle(color: p.muted, fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 4),
            child: GuestFavoriteButton(controller: programCtrl, run: run),
          ),
        ],
      ),
    );
  }

  Widget _message(GuestPalette p, String text, {Widget? action}) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_note_outlined, size: 42, color: p.muted),
              const SizedBox(height: 16),
              Text(
                text,
                style: TextStyle(color: p.ink, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[const SizedBox(height: 12), action],
            ],
          ),
        ),
      );
}
