export 'motion.dart';

import 'package:flutter/widgets.dart';

import 'scheme.dart';

export 'scheme.dart';

/// Quiet gold, chosen by Amar on 2026-12-10: gold kept for the one main
/// action, the active state, alerts and the crest; outlines, links,
/// counters and icon discs in cream; lighter cards (fainter edge, softer
/// shadow, flatter fill). `--dart-define=LOOK_QUIET=false` shows the former
/// look in review builds.
const lookQuiet = bool.fromEnvironment('LOOK_QUIET', defaultValue: true);

/// Apple's blue for buttons, links and what is chosen, from the screens Amar
/// sent on 22 December 2026; `false` keeps them ink.
const lookBlue = bool.fromEnvironment('LOOK_BLUE', defaultValue: true);

/// Colour tokens. Every getter reads the current [Scheme] (ivory by day,
/// ink by night), so nothing here is `const`: screens rebuild when the
/// scheme changes (lib/app/theme_mode.dart).
///
/// The older names (gold, night, surface…) are kept and mapped onto the
/// « Ivoire & encre » roles, so every screen follows the new look:
/// « gold » is now the main ink (buttons, active state), [accent] the one
/// warm amber kept for VIP, « now » and kickers.
abstract final class Palette {
  static Scheme get _s => Scheme.current;

  // ---- Ivoire & encre roles ----
  static Color get page => _s.page;
  static Color get pageDeep => _s.pageDeep;

  /// The moving part of a segmented control at night (Apple's 636366,
  /// a touch darker so its label keeps its contrast).
  static const thumb = Color(0xFF545456);
  static Color get card => _s.card;

  /// The one bold band of a page: ink by day, a box like the others at
  /// night, where a white band would dazzle.
  static Color get hero => Scheme.current.isDark ? card : brand;
  static Color get onHero => Scheme.current.isDark ? text : onBrand;

  /// What is said second on that band.
  static Color get softOnHero =>
      Scheme.current.isDark ? const Color(0xFFBABAC0) : const Color(0xFFC7C7CC);
  static Color get accentOnHero => Scheme.current.isDark ? accent : accentOnInk;

  /// Amber readable on an ink surface (the other look's amber).
  static Color get accentOnInk =>
      _s.isDark ? Scheme.ivoire.accent : const Color(0xFFFBBF24);
  static Color get inner => _s.inner;
  static Color get innerHigh => _s.innerHigh;
  static Color get border => _s.border;

  /// The « S » and the wall screens: black by day, white by night.
  static Color get brand => _s.ink;
  static Color get onBrand => _s.onInk;

  /// A portrait without a photo: Apple's grey disc, white letters.
  static const portrait = Color(0xFF6E6E73);

  /// What one presses or has chosen, with [onInk] on it: Apple's blue, or
  /// ink with `--dart-define=LOOK_BLUE=false`.
  /// On the red, green and amber fills, which are light at night.
  static Color get onStatus => _s.onInk;

  /// Red that holds white words: counters, today, hanging up. The same by
  /// day and by night, as on an iPhone.
  static Color get redFill => _s.redFill;
  static Color get onRed => const Color(0xFFFFFFFF);

  /// The call screen: the same warm, blurred dark by day and by night, as on
  /// an iPhone, with white words and glass keys.
  static const callTop = [Color(0xFF5E4335), Color(0xFF5A5243)];
  static const callBottom = [Color(0xFF3F3B36), Color(0xFF50361F)];
  static const callGlow = Color(0xFF713C2B);
  static const callLight = Color(0xFF735640);
  static const callText = Color(0xFFFFFFFF);
  static const callSoft = Color(0xD9FFFFFF);
  static const callKey = Color(0x29FFFFFF);
  static const callRim = Color(0x4DFFFFFF);

  /// A key switched on: white, with a dark icon.
  static const callKeyOn = Color(0xFFFFFFFF);
  static const callOnKey = Color(0xFF1C1C1E);

  /// Apple's green for answering and calling, in its darker, legible cut.
  static const callGreen = Color(0xFF248A3D);

  /// The call reduced to a black island at the top, its time in green.
  static const island = Color(0xFF000000);
  static const islandGreen = Color(0xFF30D158);
  static Color get ink => lookBlue ? _s.tintFill : _s.ink;
  static Color get onInk => lookBlue ? const Color(0xFFFFFFFF) : _s.onInk;

  /// Apple's soft second button: a wash of the blue under blue words.
  static Color get tintSoft => _s.isDark ? soft(ink, .22) : soft(gold, .114);
  static Color get accent => _s.accent;
  static Color get accentSoft => _s.accentSoft;
  static Color get urgent => _s.urgent;
  static Color get urgentSoft => _s.urgentSoft;
  static Color get ok => _s.ok;
  static Color get okSoft => _s.okSoft;
  static Color get info => _s.info;
  static Color get infoSoft => _s.infoSoft;
  static Color get violet => _s.violet;
  static Color get scrim => _s.scrim;

  /// A soft wash of [c] on a white box (badges, chips, icon tiles). Solid,
  /// so that it is as clear on the grey page as on the box.
  static Color soft(Color c, [double alpha = .12]) =>
      Color.alphaBlend(c.withValues(alpha: alpha), _s.card);

  // ---- Older names, mapped ----
  /// Page background.
  static Color get night => _s.page;

  /// Deeper page (lobby TV, tooltips).
  static Color get midnight => _s.pageDeep;

  static Color get text => _s.text;
  static Color get muted => _s.muted;

  /// Words and icons one can press, and the active state.
  static Color get gold => lookBlue ? _s.tint : _s.ink;
  static Color get goldLight => lookBlue ? _s.tintHover : _s.inkHover;

  /// Overdue, refusal and urgent states only.
  static Color get alert => _s.urgent;

  static Color get line => _s.line;
  static Color get cardBorder => _s.border;
  static Color get ghost =>
      _s.isDark ? const Color(0xFF4A4642) : const Color(0xFFD6D3D1);
  static Color get selected => _s.ink.withValues(alpha: _s.isDark ? .14 : .07);
  static Color get avatar => _s.inner;
  static Color get placeholder => _s.placeholder;
  static Color get surface => _s.card;
  static Color get surfaceHigh => _s.innerHigh;
  static Color get surfaceLow => _s.card;
  static Color get surfaceTop => _s.card;
  static Color get stroke => _s.border;

  /// The fine line round a box: a step darker than [border] by day, so a
  /// white box still shows on a modest phone screen, where F2F2F7 and
  /// white look alike.
  static Color get edge => _s.edge;

  /// Round a box: by night only, one quiet step over its fill.
  static Color get boxEdge => _s.border.withValues(alpha: .55);

  /// Round a field that stands alone: none by day, as on Apple's forms.
  static Color get fieldEdge => _s.isDark ? boxEdge : const Color(0x00FFFFFF);

  /// Round buttons and the tab bar.
  static Color get floating => _s.isDark ? _s.inner : _s.card;

  static Color get switchOn =>
      _s.isDark ? const Color(0xFF2E9E50) : const Color(0xFF248A3D);
  static Color get switchOff =>
      _s.isDark ? const Color(0xFF77777D) : const Color(0xFF8E8E93);

  /// Ground of a sheet or window.
  static Color get fieldFocus =>
      Color.alphaBlend(fill.withValues(alpha: fill.a * .5), card);
  static Color get sheet => _s.sheet;

  /// Apple's grey fill of a second button; it darkens whatever it sits on.
  static Color get fill =>
      const Color(0xFF767680).withValues(alpha: _s.isDark ? .36 : .16);
  static Color get badge => _s.muted;
  static Color get link => gold;
  static Color get counter => _s.muted;
  static Color get boxOuter => _s.card;
  static Color get boxInner => _s.inner;
  static Color get boxInnerHigh => _s.innerHigh;
  static Color get shadow => _s.shadow;
}

/// Shadows: soft and low by day (Apple / Airbnb boxes), deeper by night.
abstract final class Elevation {
  static bool get _dark => Scheme.current.isDark;

  /// Boxes carry no shadow at all, by day or by night: measured on Apple's
  /// own screens (Amar, 22 Dec), a white box stands out by its fill on the
  /// grey page. Only what floats above the page has a shade.
  static List<BoxShadow> get card => const [];

  /// A box inside a box: no shade either.
  static List<BoxShadow> get inner => const [];

  /// A round button, the thumb of a segmented control, the knob of a
  /// switch: a small shade that stays under the shape.
  static List<BoxShadow> get floating => _dark
      ? const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x141C1C1E),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ];

  /// A menu over the page: wide and faint, it fades out all round.
  static List<BoxShadow> get menu => [
    BoxShadow(
      color: Color(_dark ? 0x99000000 : 0x1F000000),
      blurRadius: 48,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> get lifted => _dark
      ? const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 40,
            offset: Offset(0, 20),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x1F1C1C1E),
            blurRadius: 40,
            offset: Offset(0, 18),
          ),
          BoxShadow(
            color: Color(0x0F1C1C1E),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ];
  static List<BoxShadow> get bar => _dark
      ? const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x141C1C1E),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ];

  /// Box fill: flat in Ivoire & encre (kept as a gradient for callers).
  static LinearGradient get fill => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Palette.card, Palette.card],
  );
}

/// The only font sizes the app uses (see the TextTheme in app_theme.dart):
/// 11 label, 13 small, 14 body, 15 button, 16 title/body large, 18, 21 card
/// title, 24, 30 headline and big numbers, 38, 46, 72 display.
/// test/scale_test.dart fails on any other fontSize.
const typeScale = <double>[
  11, 13, 14, 15, 16, 17, 18, 21, 24, 30, //
  26, 34, // phone titles, figures of the coloured boxes
  19, 20, 22, // names in a detail, as on the web
  12.5, // the last line of a done item, as on the web
  12, 28, 32, 36, 40, // sidebar, tablet titles and figures, hall screen
  38, 46, 72,
];

/// Identity, chosen by Amar on 2026-12-10 (« A + B »): French titles in
/// the interface sans, as Arabic screens already were, and a plain page
/// background (motifs stay on hero cards, the sidebar and ornaments).
/// Review builds can show the former look with
/// `--dart-define=LOOK_SANS_TITLES=false --dart-define=LOOK_PLAIN=false`.
const lookSansTitles = bool.fromEnvironment(
  'LOOK_SANS_TITLES',
  defaultValue: true,
);
const lookPlain = bool.fromEnvironment('LOOK_PLAIN', defaultValue: true);

/// Preview asked by Amar on 2026-12-11 (« like Apple's apps, box inside
/// box »): every section is a box, and what sits inside it is a smaller,
/// lighter box with concentric corners (Apple's grouped background
/// layers). The default since « Ivoire & encre » (21 December 2026);
/// `--dart-define=LOOK_BOXED=false` shows the flat cards.
/// The Mauritanian ornaments of the former « Nuit » look (frieze, star
/// lattice). Off in Ivoire & encre; `--dart-define=LOOK_ORNAMENTS=true`.
const lookOrnaments = bool.fromEnvironment('LOOK_ORNAMENTS');

const lookBoxed = bool.fromEnvironment('LOOK_BOXED', defaultValue: true);

abstract final class Weights {
  /// Names in a list: 550, between medium and semibold. Flutter counts in
  /// hundreds, so pubspec.yaml files that cut under 800.
  static const name = FontWeight.w800;
}

abstract final class Fonts {
  /// Display serif for titles, times and names.
  static const serif = lookSansTitles ? 'InterDisplay' : 'EBGaramond';

  /// Interface text. Inter is the open font closest to Apple's SF Pro,
  /// whose licence does not allow it in an Android or web app; the
  /// Display cut above is for large sizes, as SF Pro Display is.
  static const sans = 'Inter';

  /// The titles and figures of a phone: Inter's cut for 26 points.
  static const title = 'InterTitle';

  /// Arabic text.
  static const arabic = 'NotoKufiArabic';
}

/// The only gaps the app uses: 4, 8, 12, 16, 20, 24, 32, 40, 64.
/// test/scale_test.dart fails on any other SizedBox gap or EdgeInsets.all.
abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const sm = 12.0;
  static const m = 16.0;
  static const card = 20.0;
  static const xl2 = 32.0;
  static const l = 24.0;
  static const xl = 40.0;
  static const xxl = 64.0;
}

abstract final class Radii {
  static const card = 26.0;
  static const chip = 999.0;
  static const field = 20.0;

  /// Buttons are capsules, whatever their height.
  static const button = 999.0;

  /// Boxed look: the outer box, and the boxes inside it (outer radius
  /// minus the box padding, so the corners stay concentric).
  static const box = 26.0;
  static const inner = 16.0;

  /// Sheets and windows, and the small menus.
  static const sheet = 34.0;
  static const menu = 26.0;

  /// Boxes on phones.
  static const boxPhone = 22.0;
}

/// Minimum interactive size (accessibility).
const double kMinTouch = 44;
