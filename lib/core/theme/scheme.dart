import 'package:flutter/widgets.dart';

/// The two looks of « Ivoire & encre » (chosen by Amar on 11 December 2026):
/// ivory by day, ink by night (asked on 21 December 2026, automatic or by
/// hand). Every colour of the app comes from one [Scheme]; screens never
/// write a raw colour (test/no_raw_colors_test.dart).
///
/// Later, the look settings (theme presets) only add more [Scheme]s.
@immutable
class Scheme {
  const Scheme({
    required this.name,
    required this.brightness,
    required this.page,
    required this.pageDeep,
    required this.card,
    required this.inner,
    required this.innerHigh,
    required this.border,
    required this.line,
    required this.text,
    required this.muted,
    required this.placeholder,
    required this.ink,
    required this.inkHover,
    required this.onInk,
    required this.accent,
    required this.accentSoft,
    required this.urgent,
    required this.urgentSoft,
    required this.ok,
    required this.okSoft,
    required this.info,
    required this.infoSoft,
    required this.violet,
    required this.shadow,
    required this.scrim,
  });

  final String name;
  final Brightness brightness;

  /// The page behind every box.
  final Color page;

  /// A deeper page: the lobby TV, sheets' backdrops.
  final Color pageDeep;

  /// Boxes (cards, sheets, bars).
  final Color card;

  /// Boxes inside a box, fields, tracks.
  final Color inner;

  /// Hovered or pressed inner box.
  final Color innerHigh;

  /// Box edges.
  final Color border;

  /// Hairlines between rows.
  final Color line;

  final Color text;
  final Color muted;
  final Color placeholder;

  /// Main buttons, active states, avatars: ink by day, ivory by night.
  final Color ink;
  final Color inkHover;

  /// Text and icons on [ink].
  final Color onInk;

  /// The one warm accent (amber-gold): VIP, « now », live time, kickers.
  final Color accent;
  final Color accentSoft;

  /// Meaning only: urgent / refused, done / available, meetings / info.
  final Color urgent;
  final Color urgentSoft;
  final Color ok;
  final Color okSoft;
  final Color info;
  final Color infoSoft;
  final Color violet;

  /// Shadow under boxes, and the dim behind sheets.
  final Color shadow;
  final Color scrim;

  bool get isDark => brightness == Brightness.dark;

  /// Ivory by day: warm white page, white boxes, ink text and buttons.
  static const ivoire = Scheme(
    name: 'ivoire',
    brightness: Brightness.light,
    page: Color(0xFFFAFAF9),
    pageDeep: Color(0xFFF1EFEC),
    card: Color(0xFFFFFFFF),
    inner: Color(0xFFF5F5F4),
    innerHigh: Color(0xFFEDEBE9),
    border: Color(0xFFE7E5E4),
    line: Color(0xFFEEECEA),
    text: Color(0xFF1C1917),
    muted: Color(0xFF57534E),
    placeholder: Color(0xFF78716C),
    ink: Color(0xFF1C1917),
    inkHover: Color(0xFF44403C),
    onInk: Color(0xFFFFFFFF),
    accent: Color(0xFF9A5B06),
    accentSoft: Color(0xFFFEF3C7),
    urgent: Color(0xFFB91C1C),
    urgentSoft: Color(0xFFFEE2E2),
    ok: Color(0xFF166534),
    okSoft: Color(0xFFDCFCE7),
    info: Color(0xFF1D4ED8),
    infoSoft: Color(0xFFDBEAFE),
    violet: Color(0xFF6D28D9),
    shadow: Color(0x0F1C1917),
    scrim: Color(0x661C1917),
  );

  /// Ink by night: warm charcoal page, lifted boxes, ivory text and
  /// buttons, the same amber made a touch brighter to hold on dark.
  static const nuit = Scheme(
    name: 'nuit',
    brightness: Brightness.dark,
    page: Color(0xFF121110),
    pageDeep: Color(0xFF0B0A09),
    card: Color(0xFF1C1B19),
    inner: Color(0xFF262422),
    innerHigh: Color(0xFF2F2C29),
    border: Color(0xFF33302C),
    line: Color(0xFF2A2724),
    text: Color(0xFFF5F3EF),
    muted: Color(0xFFADA7A1),
    placeholder: Color(0xFF8F8983),
    ink: Color(0xFFF5F3EF),
    inkHover: Color(0xFFD6D3D1),
    onInk: Color(0xFF1C1917),
    accent: Color(0xFFE2A93B),
    accentSoft: Color(0xFF3A2D14),
    urgent: Color(0xFFF2877A),
    urgentSoft: Color(0xFF3D1C19),
    ok: Color(0xFF63C98F),
    okSoft: Color(0xFF16301F),
    info: Color(0xFF8AB2F5),
    infoSoft: Color(0xFF1A2740),
    violet: Color(0xFFB79CF5),
    shadow: Color(0x66000000),
    scrim: Color(0x99000000),
  );

  /// The scheme every [Palette] getter reads. Set by [ThemeModeController]
  /// (lib/app/theme_mode.dart), which then rebuilds the whole tree.
  static Scheme current = ivoire;
}
