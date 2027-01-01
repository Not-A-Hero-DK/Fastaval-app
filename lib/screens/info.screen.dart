import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/core/theme/guest_palette.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:fastaval_app/widgets/guest/guest_components.dart';
import 'package:fastaval_app/widgets/guest_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

/// The same published config used by the legacy Info screen; injectable for
/// rendering and testing without Firebase or real attendee data.
class GuestInfoContent {
  const GuestInfoContent({
    required this.boxes,
    required this.services,
    required this.stores,
  });
  factory GuestInfoContent.current(ConfigService config) => GuestInfoContent(
        boxes: config.getInfoScreenBoxes(),
        services: config.getServiceOpeningHours(),
        stores: config.getStoreOpeningHours(),
      );
  final List<dynamic> boxes;
  final Map<String, Map<String, String>> services;
  final Map<String, dynamic> stores;

  List<Map> items(String title, String icon) {
    for (final box in boxes.whereType<Map>()) {
      if (box['title'] == title || box['icon'] == icon) {
        final values = box['items'];
        if (values is List) return values.whereType<Map>().toList();
      }
    }
    return [];
  }
}

class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key, this.content, this.config});
  final GuestInfoContent? content;
  final ConfigService? config;
  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  ConfigService get config => widget.config ?? ConfigService.instance;

  @override
  Widget build(BuildContext context) => widget.content != null
      ? _buildContent(context, widget.content!)
      : Obx(() => _buildContent(context, GuestInfoContent.current(config)));

  Widget _buildContent(BuildContext context, GuestInfoContent data) {
    final p = GuestPalette.of(context);
    final refreshing = widget.content == null && config.isRefreshing.value;
    final status = widget.content == null ? config.status.value : null;
    final isLoading = refreshing || status == GuestInfoStatus.loading;
    final fetchedAt =
        widget.content == null ? config.snapshot.value?.fetchedAt : null;
    final safeItems = data.items('info.safe.title', 'phone');
    final wifi = data.items('info.wifi.title', 'wifi');
    final transport = data.items(
      'info.transportAndParking.title',
      'local_parking',
    );
    return Theme(
      data: p.theme(context),
      child: Scaffold(
        backgroundColor: p.canvas,
        body: Column(
          children: [
            GuestMasthead(
              title: tr('bottomNavigation.information'),
              subtitle: 'Hobro · Foreningen Alea',
              action: widget.content != null
                  ? null
                  : IconButton(
                      tooltip: tr('guest.refreshInfo'),
                      onPressed: isLoading ? null : () => config.refresh(),
                      icon: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.refresh, color: p.ink),
                    ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (status != null && status != GuestInfoStatus.fresh) ...[
                    GuestPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GuestSectionHeading(tr('guest.statusTitle')),
                          GuestStatus(
                            padding: EdgeInsets.zero,
                            message: tr(
                              status == GuestInfoStatus.loading
                                  ? 'guest.infoLoading'
                                  : status == GuestInfoStatus.stale
                                      ? 'guest.infoStale'
                                      : 'guest.infoUnavailable',
                            ),
                            detail: fetchedAt == null
                                ? null
                                : '${tr('common.updated')} ${DateFormat.yMMMd(context.locale.languageCode).add_Hm().format(fetchedAt.toLocal())}',
                            loading: isLoading,
                            retry: isLoading ? null : () => config.refresh(),
                          ),
                          TextButton(
                            onPressed: () => _open(
                              context,
                              Uri.https('fastaval.dk'),
                              errorKey: 'guest.websiteUnavailable',
                            ),
                            child: Text(tr('guest.website')),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _safety(context, p, safeItems,
                      useOfflineHint:
                          status != null && status != GuestInfoStatus.fresh),
                  const SizedBox(height: 24),
                  GuestSectionHeading(tr('guest.practical')),
                  const SizedBox(height: 8),
                  _safetyEntry(
                    context,
                    p,
                    Icons.menu_book_outlined,
                    tr('guest.glossary'),
                    tr('guest.onWebsite'),
                    Uri.parse(
                      context.locale.languageCode == 'da'
                          ? 'https://fastaval.dk/ordbog/'
                          : 'https://fastaval.dk/en/ordbog/',
                    ),
                  ),
                  const SizedBox(height: 8),
                  _safetyEntry(
                    context,
                    p,
                    Icons.explore_outlined,
                    tr('guest.newToFastaval'),
                    tr('guest.onWebsite'),
                    Uri.parse(
                      context.locale.languageCode == 'da'
                          ? 'https://fastaval.dk/ny-paa-fastaval/'
                          : 'https://fastaval.dk/en/new-to-fastaval/',
                    ),
                  ),
                  const SizedBox(height: 8),
                  _hours(context, p, data.services, data.stores),
                  if (wifi.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _configPanel(
                      context,
                      p,
                      tr('info.wifi.title'),
                      Icons.wifi,
                      wifi,
                    ),
                  ],
                  const SizedBox(height: 10),
                  _textPanel(
                    p,
                    tr('info.lostAndFound.title'),
                    Icons.move_to_inbox_outlined,
                    tr('info.lostAndFound.text'),
                  ),
                  if (transport.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _configPanel(
                      context,
                      p,
                      tr('info.transportAndParking.title'),
                      Icons.local_parking,
                      transport,
                    ),
                  ],
                  const SizedBox(height: 10),
                  _textPanel(
                    p,
                    tr('info.fastaWear.title'),
                    Icons.shopping_bag_outlined,
                    tr('info.fastaWear.text'),
                  ),
                  for (final item in safeItems.where(
                    (i) => i['text'] == 'info.safe.heroForce',
                  )) ...[
                    const SizedBox(height: 10),
                    _configPanel(
                      context,
                      p,
                      tr('info.safe.heroForce'),
                      Icons.volunteer_activism_outlined,
                      [item],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _safety(BuildContext context, GuestPalette p, List<Map> items,
      {bool useOfflineHint = false}) {
    Map? find(String key) {
      for (final item in items) {
        if (item['text'] == key && _value(item).isNotEmpty) return item;
      }
      return null;
    }

    final host = find('info.safe.safetyHost');
    final general = find('info.safe.dutyGeneral');
    final mail = find('info.safe.safetyMail');
    final official = context.locale.languageCode == 'da'
        ? 'https://fastaval.dk/tryghedsvaerter/'
        : 'https://fastaval.dk/en/safety-hosts/';
    return GuestPanel(
      highlighted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GuestSectionHeading(
            tr('guest.safetyTitle'),
            icon: Icons.health_and_safety_outlined,
            color: p.safetyInk,
          ),
          const SizedBox(height: 12),
          _safetyEntry(
            context,
            p,
            Icons.support_agent,
            tr('guest.safetyHosts'),
            tr('guest.safetyHostsHint'),
            Uri.parse(official),
          ),
          const SizedBox(height: 8),
          _safetyEntry(
            context,
            p,
            Icons.self_improvement,
            tr('guest.quietRoom'),
            tr('guest.quietRoomHint'),
            null,
          ),
          const SizedBox(height: 12),
          Text(
            tr('guest.safetyDescription'),
            style: TextStyle(color: p.safetyInk, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 12),
          if (host != null &&
              host['type'] == 'phone' &&
              _uri(host) != null) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _open(context, _uri(host)!),
                style: FilledButton.styleFrom(
                  backgroundColor: p.safetyAction,
                  foregroundColor: p.safetyActionInk,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(
                  '${tr('guest.callSafetyHosts')} · ${_display(host)}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ] else ...[
            Text(
              tr(useOfflineHint
                  ? 'guest.safetyUnavailable'
                  : 'guest.safetyContactUnavailable'),
              style: TextStyle(color: p.safetyInk),
            ),
            const SizedBox(height: 8),
          ],
          if (general != null) ...[
            _configRow(context, p, general, color: p.safetyInk),
            const SizedBox(height: 8),
          ],
          if (mail != null) ...[
            _configRow(context, p, mail, color: p.safetyInk),
            Text(
              tr('guest.safeMailHint'),
              style: TextStyle(color: p.safetyInk, fontSize: 13),
            ),
            const SizedBox(height: 8),
          ],
          for (final item in items.where(
            (i) => !{
              'info.safe.safetyHost',
              'info.safe.dutyGeneral',
              'info.safe.safetyMail',
              'info.safe.heroForce',
            }.contains(i['text']),
          ))
            _configRow(context, p, item, color: p.safetyInk),
          TextButton(
            onPressed: () =>
                _open(context, Uri.parse('https://fastaval.dk/tryghed/')),
            style: TextButton.styleFrom(
              foregroundColor: p.safetyInk,
              minimumSize: const Size(48, 48),
            ),
            child: Text(
              tr('guest.safetyMore'),
              style: const TextStyle(decoration: TextDecoration.underline),
            ),
          ),
          Divider(color: p.subtleOutline),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                tr('guest.immediateDanger'),
                style: TextStyle(
                  color: p.safetyInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
              FilledButton(
                onPressed: () =>
                    _open(context, Uri(scheme: 'tel', path: '112')),
                style: FilledButton.styleFrom(
                  backgroundColor: p.error,
                  foregroundColor:
                      p.dark ? const Color(0xFF410002) : Colors.white,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(tr('guest.call112')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _safetyEntry(
    BuildContext context,
    GuestPalette p,
    IconData icon,
    String title,
    String detail,
    Uri? uri,
  ) =>
      Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: p.subtleOutline),
        ),
        child: InkWell(
          onTap: uri == null ? null : () => _open(context, uri),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(icon, color: p.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                            color: p.ink, fontWeight: FontWeight.w700),
                      ),
                      Text(detail,
                          style: TextStyle(color: p.muted, fontSize: 13)),
                    ],
                  ),
                ),
                if (uri != null) Icon(Icons.chevron_right, color: p.ink),
              ],
            ),
          ),
        ),
      );

  String _value(Map item) => item['value']?.toString().trim() ?? '';
  String _display(Map item) =>
      item['valueDisplay']?.toString().trim() ?? _value(item);
  String _translate(String raw) => raw.contains('.') ? tr(raw) : raw;
  Uri? _uri(Map item) {
    final value = _value(item);
    if (item['type'] == 'phone' &&
        RegExp(r'^\+?[0-9 ()-]{6,20}$').hasMatch(value) &&
        value.replaceAll(RegExp(r'[^0-9]'), '').split('').any((d) => d != '0'))
      return Uri(scheme: 'tel', path: value);
    if (item['type'] == 'email' &&
        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value))
      return Uri(scheme: 'mailto', path: value);
    return null;
  }

  Future<void> _open(
    BuildContext context,
    Uri uri, {
    String errorKey = 'guest.cannotOpen',
  }) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      /* Show the same honestly labelled failure state. */
    }
    if (context.mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(errorKey))));
  }

  Widget _configRow(
    BuildContext context,
    GuestPalette p,
    Map item, {
    Color? color,
  }) {
    final label = _translate(item['text']?.toString() ?? '');
    final value = _display(item);
    if (label.isEmpty || value.isEmpty) return const SizedBox.shrink();
    final uri = _uri(item);
    final fg = color ?? p.ink;
    if (uri != null)
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => _open(context, uri),
          style: TextButton.styleFrom(
            foregroundColor: fg,
            minimumSize: const Size(48, 48),
          ),
          child: Text(
            '$label · $value',
            style: const TextStyle(decoration: TextDecoration.underline),
            textAlign: TextAlign.start,
          ),
        ),
      );
    if (item['type'] == 'phone' || item['type'] == 'email')
      return _labelValue(context, p, label, tr('guest.notProvided'), color: fg);
    return _labelValue(context, p, label, value, color: fg);
  }

  Widget _labelValue(
    BuildContext context,
    GuestPalette p,
    String label,
    String value, {
    Color? color,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fg = color ?? p.ink;
            final vertical = constraints.maxWidth < 270 ||
                MediaQuery.textScalerOf(context).scale(14) > 20;
            final left = Text(label, style: TextStyle(color: fg));
            final right = Text(
              value,
              style: TextStyle(color: fg, fontWeight: FontWeight.w600),
            );
            return vertical
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [left, right],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: left),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: right,
                        ),
                      ),
                    ],
                  );
          },
        ),
      );

  Widget _configPanel(
    BuildContext context,
    GuestPalette p,
    String title,
    IconData icon,
    List<Map> items,
  ) =>
      GuestPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GuestSectionHeading(title, icon: icon),
            const SizedBox(height: 8),
            for (final item in items) _configRow(context, p, item),
          ],
        ),
      );
  Widget _textPanel(GuestPalette p, String title, IconData icon, String text) =>
      GuestPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GuestSectionHeading(title, icon: icon),
            const SizedBox(height: 8),
            Text(text, style: TextStyle(color: p.ink, height: 1.4)),
          ],
        ),
      );

  Widget _hours(
    BuildContext context,
    GuestPalette p,
    Map<String, Map<String, String>> services,
    Map<String, dynamic> stores,
  ) {
    final rows = <Widget>[];
    for (final entry in services.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key))) {
      if (entry.value.isEmpty) continue;
      rows.add(
        _hoursGroup(p, tr('info.openHours.${entry.key}.title'), [
          for (final day
              in entry.value.entries.toList()
                ..sort((a, b) => a.key.compareTo(b.key)))
            _labelValue(
              context,
              p,
              tr('info.openHours.${entry.key}.${day.key}'),
              day.value,
            ),
        ]),
      );
    }
    for (final entry in stores.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key))) {
      if (entry.value is! Map) continue;
      final values = entry.value as Map;
      final title = _translate(values['title']?.toString() ?? entry.key);
      final location = _translate(values['location']?.toString() ?? '');
      final labels = <Widget>[];
      if (values['days'] is List && (values['days'] as List).isNotEmpty) {
        for (final day in (values['days'] as List).whereType<Map>()) {
          final label = (day['title']?.toString() ?? '')
              .split('-')
              .map(_translate)
              .join('-');
          final time = day['time']?.toString() ?? '';
          if (label.isNotEmpty || time.isNotEmpty)
            labels.add(_labelValue(context, p, label, time));
        }
      } else {
        for (final day in values.entries
            .where((e) => e.key.toString().startsWith('day'))
            .toList()
          ..sort((a, b) => a.key.toString().compareTo(b.key.toString()))) {
          labels.add(
            _labelValue(
              context,
              p,
              tr('info.stores.${entry.key}.${day.key}'),
              day.value.toString(),
            ),
          );
        }
      }
      if (labels.isNotEmpty)
        rows.add(
          _hoursGroup(
            p,
            location.isEmpty ? title : '$title · $location',
            labels,
          ),
        );
    }
    return GuestPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GuestSectionHeading(
            tr('info.openHours.title'),
            icon: Icons.access_time,
          ),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            Text(tr('guest.hoursUnavailable'), style: TextStyle(color: p.muted))
          else
            ...rows,
        ],
      ),
    );
  }

  Widget _hoursGroup(GuestPalette p, String title, List<Widget> children) =>
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: Text(
          title,
          style: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
        ),
        iconColor: p.accent,
        collapsedIconColor: p.ink,
        children: children,
      );
}
