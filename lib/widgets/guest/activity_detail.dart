import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/program.controller.dart';
import 'package:fastaval_app/core/theme/guest_palette.dart';
import 'package:fastaval_app/helpers/formatting.dart';
import 'package:fastaval_app/models/activity_item.model.dart';
import 'package:fastaval_app/models/activity_run.model.dart';
import 'package:fastaval_app/widgets/guest/guest_components.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

String guestActivityTitle(ActivityItem activity, String locale) {
  final preferred = locale == 'da' ? activity.daTitle : activity.enTitle;
  final fallback = locale == 'da' ? activity.enTitle : activity.daTitle;
  return preferred.trim().isNotEmpty ? preferred : fallback;
}

String guestActivityType(ActivityItem activity) {
  const types = {
    'braet',
    'designer',
    'gds',
    'junior',
    'magic',
    'ottoviteter',
    'rolle',
    'spilleder',
    'system',
    'live',
    'workshop',
    'figur',
  };
  if (activity.type == 'rolle') return tr('guest.roleplay');
  return types.contains(activity.type)
      ? tr('activityType.${activity.type}')
      : tr('guest.activity');
}

IconData guestActivityIcon(String type) => switch (type) {
      'braet' || 'designer' => Icons.casino_outlined,
      'rolle' || 'live' || 'spilleder' => Icons.theater_comedy_outlined,
      'gds' => Icons.volunteer_activism_outlined,
      'junior' => Icons.family_restroom,
      _ => Icons.event_outlined,
    };

String guestDuration(double hours) {
  if (!hours.isFinite || hours <= 0) return tr('guest.notProvided');
  final minutes = (hours * 60).round();
  if (minutes <= 0) return tr('guest.notProvided');
  final hrs = minutes ~/ 60;
  final rem = minutes % 60;
  return [
    if (hrs > 0) '$hrs ${tr('guest.hourShort')}',
    if (rem > 0) '$rem ${tr('guest.minuteShort')}',
  ].join(' ');
}

class GuestFavoriteButton extends StatelessWidget {
  const GuestFavoriteButton({
    super.key,
    required this.controller,
    required this.run,
  });
  final ProgramController controller;
  final ActivityRun run;

  @override
  Widget build(BuildContext context) {
    final p = GuestPalette.of(context);
    return Obx(() {
      final saved = controller.favorites.contains(run.id);
      final label = tr(saved ? 'common.unfavorite' : 'common.favorite');
      return Semantics(
        selected: saved,
        child: IconButton(
          tooltip: label,
          onPressed: () => controller.toggleFavorite(run.id),
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: saved ? p.actionInk : p.accent,
            backgroundColor: saved ? p.selected : null,
          ),
          icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
        ),
      );
    });
  }
}

void openGuestActivity(
  BuildContext context,
  ProgramController controller,
  ActivityItem activity,
  ActivityRun run,
) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => GuestActivityScreen(
        controller: controller,
        activity: activity,
        run: run,
      ),
    ),
  );
}

class GuestActivityScreen extends StatelessWidget {
  const GuestActivityScreen({
    super.key,
    required this.controller,
    required this.activity,
    required this.run,
  });
  final ProgramController controller;
  final ActivityItem activity;
  final ActivityRun run;

  @override
  Widget build(BuildContext context) {
    final p = GuestPalette.of(context);
    final language = context.locale.languageCode;
    final localText = language == 'da' ? activity.daText : activity.enText;
    final otherText = language == 'da' ? activity.enText : activity.daText;
    final description = localText.trim().isNotEmpty ? localText : otherText;
    final fallback = localText.trim().isEmpty && otherText.trim().isNotEmpty;
    final languageName = getLanguage(activity.language);
    final past = DateTime.now().millisecondsSinceEpoch >= run.stop * 1000;
    final room = run.localeName.trim();
    return Theme(
      data: p.theme(context),
      child: Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Column(
            children: [
              GuestMasthead(
                title: tr('guest.activity'),
                leading: BackButton(color: p.ink),
                action: GuestFavoriteButton(controller: controller, run: run),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(
                          guestActivityIcon(activity.type),
                          size: 18,
                          color: p.accent,
                        ),
                        Text(
                          guestActivityType(activity),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: p.accent,
                          ),
                        ),
                        if (past)
                          Text(
                            tr('guest.past'),
                            style: TextStyle(color: p.muted),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${formatDay(run.start)} · ${formatTime(run.start)}–${formatTime(run.stop)}',
                      style: TextStyle(
                        color: p.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Semantics(
                      header: true,
                      child: Text(
                        guestActivityTitle(activity, language),
                        style: TextStyle(
                          color: p.ink,
                          fontSize: 28,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    GuestPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.place_outlined, color: p.accent),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr('common.place'),
                                      style: TextStyle(color: p.muted),
                                    ),
                                    Text(
                                      room.isEmpty
                                          ? tr('guest.notProvided')
                                          : room,
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: p.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tr('guest.roomUnmarked'),
                            style: TextStyle(color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final compact = width >= 320 &&
                            MediaQuery.textScalerOf(context).scale(14) <= 19;
                        final facts = [
                          _fact(tr('guest.duration'),
                              guestDuration(activity.playHours), p),
                          _fact(
                              tr('common.players'),
                              activity.maxPlayers > 0
                                  ? '${activity.minPlayers}–${activity.maxPlayers}'
                                  : tr('guest.notProvided'),
                              p),
                          _fact(
                              tr('common.language'),
                              languageName.isEmpty
                                  ? tr('guest.notProvided')
                                  : languageName,
                              p),
                        ];
                        if (compact)
                          return IntrinsicHeight(
                              child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                for (var index = 0;
                                    index < facts.length;
                                    index++) ...[
                                  if (index > 0) const SizedBox(width: 8),
                                  Expanded(child: facts[index])
                                ]
                              ]));
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var index = 0;
                                  index < facts.length;
                                  index++) ...[
                                if (index > 0) const SizedBox(height: 8),
                                facts[index]
                              ]
                            ]);
                      },
                    ),
                    const SizedBox(height: 22),
                    if (description.trim().isNotEmpty) ...[
                      GuestSectionHeading(tr('common.description')),
                      const SizedBox(height: 8),
                      if (fallback)
                        Text(
                          tr('guest.translationFallback'),
                          style: TextStyle(color: p.muted),
                        ),
                      Text(
                        description,
                        style: TextStyle(
                          color: p.ink,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    GuestPanel(
                      highlighted: true,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: p.safetyInk),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr('guest.bookmarkNote'),
                              style: TextStyle(color: p.safetyInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fact(String label, String value, GuestPalette p) => GuestPanel(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: p.muted)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: p.ink, fontWeight: FontWeight.w600, fontSize: 16)),
        ]),
      );
}
