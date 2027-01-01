import 'package:flutter/material.dart';

/// Tokens from the approved Fastaval Stitch design. Scoped to migrated guest
/// views so legacy screens keep their existing theme until they are migrated.
@immutable
class GuestPalette {
  const GuestPalette({required this.dark});

  factory GuestPalette.of(BuildContext context) => GuestPalette(
        dark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      );

  final bool dark;
  Color get canvas => dark ? const Color(0xFF101D2A) : const Color(0xFFF5DEBE);
  Color get card => dark ? const Color(0xFF192B3B) : const Color(0xFFFFEDDA);
  Color get raised => dark ? const Color(0xFF23384A) : const Color(0xFFFFD391);
  Color get bar => dark ? const Color(0xFF152534) : const Color(0xFFE7AA65);
  Color get ink => dark ? const Color(0xFFF0F5FA) : const Color(0xFF26170E);
  Color get muted => dark ? const Color(0xFFB8C7D6) : const Color(0xFF604633);
  Color get mastheadMuted => dark ? muted : const Color(0xFF513824);
  Color get outline => dark ? const Color(0xFF7B93A8) : const Color(0xFF7A5B44);
  Color get subtleOutline =>
      dark ? const Color(0xFF2D455B) : const Color(0xFFD4AE82);
  Color get accent => dark ? const Color(0xFFF9AD1B) : const Color(0xFF8B5000);
  Color get selected =>
      dark ? const Color(0xFFF9AD1B) : const Color(0xFFFF9700);
  Color get actionInk => const Color(0xFF101D2A);
  Color get safety => dark ? const Color(0xFF1C3447) : const Color(0xFFC9ECFF);
  Color get safetyInk =>
      dark ? const Color(0xFFE6F4FF) : const Color(0xFF103443);
  Color get safetyAction =>
      dark ? const Color(0xFFC9ECFF) : const Color(0xFF1E4D63);
  Color get safetyActionInk => dark ? const Color(0xFF101D2A) : Colors.white;
  Color get error => dark ? const Color(0xFFFFB4AB) : const Color(0xFFB3261E);

  ThemeData theme(BuildContext context) {
    final base = Theme.of(context);
    final colors = dark ? const ColorScheme.dark() : const ColorScheme.light();
    final scheme = colors.copyWith(
      primary: accent,
      onPrimary: dark ? actionInk : Colors.white,
      primaryContainer: selected,
      onPrimaryContainer: actionInk,
      secondary: safetyAction,
      onSecondary: safetyActionInk,
      secondaryContainer: safety,
      onSecondaryContainer: safetyInk,
      surface: canvas,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLow: card,
      surfaceContainer: raised,
      surfaceContainerHigh: bar,
      outline: outline,
      outlineVariant: subtleOutline,
      error: error,
      onError: dark ? const Color(0xFF410002) : Colors.white,
    );
    final text = ThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
    ).textTheme;
    return base.copyWith(
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      textTheme: text.apply(bodyColor: ink, displayColor: ink),
      dividerColor: subtleOutline,
      iconTheme: IconThemeData(color: ink),
    );
  }
}
