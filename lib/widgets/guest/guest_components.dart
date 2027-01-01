import 'package:fastaval_app/core/theme/guest_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class GuestMasthead extends StatelessWidget {
  const GuestMasthead({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final p = GuestPalette.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: p.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: CustomPaint(
        painter: _MastheadWaves(p),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (leading != null) leading!,
              // Original official 400px Pingu lockups, not recoloured.
              if (leading == null) ...[
                Image.asset(
                  p.dark
                      ? 'assets/images/pingu-1b-white.png'
                      : 'assets/images/pingu-1b-black.png',
                  width: 38,
                  height: 38,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: TextStyle(
                          color: p.ink,
                          fontSize: 22,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(color: p.mastheadMuted, fontSize: 13),
                      ),
                  ],
                ),
              ),
              if (action != null) action!,
            ],
          ),
        ),
      ),
    );
  }
}

class _MastheadWaves extends CustomPainter {
  const _MastheadWaves(this.palette);
  final GuestPalette palette;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.bar);
    final wave = Path()
      ..moveTo(0, size.height * .48)
      ..quadraticBezierTo(
        size.width * .45,
        size.height * .92,
        size.width,
        size.height * .42,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = palette.raised.withValues(alpha: .35),
    );
  }

  @override
  bool shouldRepaint(covariant _MastheadWaves oldDelegate) =>
      oldDelegate.palette.dark != palette.dark;
}

class GuestPanel extends StatelessWidget {
  const GuestPanel({
    super.key,
    required this.child,
    this.highlighted = false,
    this.padding = const EdgeInsets.all(14),
  });
  final Widget child;
  final bool highlighted;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = GuestPalette.of(context);
    return Material(
      color: highlighted ? p.safety : p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.subtleOutline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class GuestSectionHeading extends StatelessWidget {
  const GuestSectionHeading(this.title, {super.key, this.icon, this.color});
  final String title;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final foreground = color ?? GuestPalette.of(context).ink;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ),
        if (icon != null) ...[
          const SizedBox(width: 8),
          Icon(icon, color: foreground),
        ],
      ],
    );
  }
}

class GuestNavigationBar extends StatelessWidget {
  const GuestNavigationBar(
      {super.key,
      required this.items,
      required this.current,
      required this.onTap,
      this.unreadLabel});
  final List<BottomNavigationBarItem> items;
  final int current;
  final ValueChanged<int> onTap;
  final String? unreadLabel;
  @override
  Widget build(BuildContext context) {
    final p = GuestPalette.of(context);
    return Material(
      color: p.bar,
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(12);
            final columns = scale > 17 ? 3 : 5;
            final width = constraints.maxWidth / columns;
            return Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (var index = 0; index < items.length; index++)
                  SizedBox(
                    width: width,
                    child: Semantics(
                      button: true,
                      selected: current == index,
                      label: index == items.length - 1 && unreadLabel != null
                          ? '${items[index].label}, $unreadLabel'
                          : items[index].label,
                      child: InkWell(
                        onTap: () => onTap(index),
                        child: ExcludeSemantics(
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 56),
                            color: current == index ? p.selected : null,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 6,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconTheme(
                                  data: IconThemeData(
                                    color:
                                        current == index ? p.actionInk : p.ink,
                                    size: 23,
                                  ),
                                  child: current == index
                                      ? items[index].activeIcon
                                      : items[index].icon,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  items[index].label ?? '',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color:
                                        current == index ? p.actionInk : p.ink,
                                    fontSize: 12,
                                    fontWeight: current == index
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
