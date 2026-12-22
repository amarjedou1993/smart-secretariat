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
    required this.sheet,
    required this.edge,
    required this.inner,
    required this.innerHigh,
    required this.border,
    required this.line,
    required this.text,
    required this.muted,
    required this.placeholder,
    required this.ink,
    required this.inkHover,
    required this.tint,
    required this.tintFill,
    required this.tintHover,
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

  /// Ground of a sheet or window, under its boxes.
  final Color sheet;

  /// The fine line round a box: strong enough for a modest phone screen.
  final Color edge;

  /// Hairlines between rows.
  final Color line;

  final Color text;
  final Color muted;
  final Color placeholder;

  /// Main buttons, active states, avatars: ink by day, ivory by night.
  final Color ink;
  final Color inkHover;

  /// Everything one can press or that is chosen (Apple's blue): [tint] for
  /// words and icons, [tintFill] under white words. Deeper than Apple's
  /// own 3B86F7, on which white words only reach 3.5:1.
  final Color tint;
  final Color tintFill;
  final Color tintHover;

  /// Text and icons on [ink].
  final Color onInk;

  /// The one warm accent (amber-gold): VIP, « now », live time, kickers.
  final Color accent;
  final Color accentSoft;

  /// Meaning only: urgent / refused, done / available, meetings / info.
  final Color urgent;
  final Color urgentSoft;
  Color get redFill => const Color(0xFFD9342B);
  final Color ok;
  final Color okSoft;
  final Color info;
  final Color infoSoft;
  final Color violet;

  /// Shadow under boxes, and the dim behind sheets.
  final Color shadow;
  final Color scrim;

  bool get isDark => brightness == Brightness.dark;

  /// By day: Apple's grouped backgrounds (systemGroupedBackground F2F2F7
  /// under white boxes, system greys for edges), ink text and buttons.
  /// Small grey text is darker than Apple's secondaryLabel, which would
  /// fall under 4.5:1 here.
  static const ivoire = Scheme(
    name: 'ivoire',
    brightness: Brightness.light,
    page: Color(0xFFF2F2F7),
    pageDeep: Color(0xFFF2F2F7),
    card: Color(0xFFFFFFFF),
    sheet: Color(0xFFF2F2F7),
    edge: Color(0xFFDCDCE3),
    inner: Color(0xFFF2F2F7),
    innerHigh: Color(0xFFE5E5EA),
    border: Color(0xFFE5E5EA),
    line: Color(0xFFE5E5EA),
    text: Color(0xFF1C1C1E),
    muted: Color(0xFF55555B),
    placeholder: Color(0xFF6E6E73),
    ink: Color(0xFF1C1C1E),
    inkHover: Color(0xFF3A3A3C),
    onInk: Color(0xFFFFFFFF),
    tint: Color(0xFF0062D6),
    tintFill: Color(0xFF0062D6),
    tintHover: Color(0xFF0053B5),
    accent: brandAccent,
    accentSoft: Color(0xFFFEF3C7),
    urgent: Color(0xFFB91C1C),
    urgentSoft: Color(0xFFFEE2E2),
    ok: Color(0xFF166534),
    okSoft: Color(0xFFDCFCE7),
    info: Color(0xFF1D4ED8),
    infoSoft: Color(0xFFDBEAFE),
    violet: Color(0xFF6D28D9),
    shadow: Color(0x0F1C1C1E),
    scrim: Color(0x33000000),
  );

  /// By night: Apple's black page with boxes one step lighter than iOS'
  /// own 1C1C1E, which melted into the black on Amar's phone (22 Dec), and
  /// the same amber made a touch brighter to hold on dark.
  static const nuit = Scheme(
    name: 'nuit',
    brightness: Brightness.dark,
    page: Color(0xFF000000),
    pageDeep: Color(0xFF000000),
    card: Color(0xFF26262A),
    sheet: Color(0xFF17171A),
    edge: Color(0xFF505056),
    inner: Color(0xFF36363B),
    innerHigh: Color(0xFF45454B),
    border: Color(0xFF4A4A50),
    line: Color(0xFF404045),
    text: Color(0xFFF5F5F7),
    muted: Color(0xFFBABAC0),
    placeholder: Color(0xFFA6A6AC),
    ink: Color(0xFFF5F5F7),
    inkHover: Color(0xFFD1D1D6),
    onInk: Color(0xFF1C1C1E),
    tint: Color(0xFF7CBBFF),
    tintFill: Color(0xFF1B6CE4),
    tintHover: Color(0xFF3A82F0),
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
    scrim: Color(0x7A000000),
  );

  /// The scheme every [Palette] getter reads. Set by [ThemeModeController]
  /// (lib/app/theme_mode.dart), which then rebuilds the whole tree.
  static Scheme current = ivoire;
}

/// The day accent as a constant, for places that need one at compile time
/// (Android notification tint).
const brandAccent = Color(0xFF9A5B06);

/// The colour of a subject (agenda, waiting room, folders…), carried by the
/// icon and title of its box on phones (Amar's pick, 22 Dec). [fill] is the
/// icon square, always under a white icon; [ink] is the title and holds
/// 4.5:1 on a box, by day and by night.
enum BoxTone {
  agenda(Color(0xFFE5484D), Color(0xFFC42B30), Color(0xFFF2877A)),
  waiting(Color(0xFF0E8F80), Color(0xFF0A7A6D), Color(0xFF5CC9B8)),
  folders(Color(0xFF5B5BD6), Color(0xFF4B4BC4), Color(0xFFA9A9F5)),
  instructions(Color(0xFFB87002), Color(0xFF9A5B06), Color(0xFFE2A93B)),
  progress(Color(0xFF2F6FEB), Color(0xFF2160D6), Color(0xFF8AB2F5)),
  people(Color(0xFF8E4EC6), Color(0xFF7A3DB0), Color(0xFFC3A1F0)),
  done(Color(0xFF2B8A4B), Color(0xFF166534), Color(0xFF63C98F)),
  past(Color(0xFF78716C), Color(0xFF57534E), Color(0xFFADA7A1));

  const BoxTone(this.fill, this._day, this._night);
  final Color fill;
  final Color _day;
  final Color _night;

  Color get ink => Scheme.current.isDark ? _night : _day;

  static const onFill = Color(0xFFFFFFFF);
}
