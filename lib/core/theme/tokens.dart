import 'package:flutter/widgets.dart';

import 'scheme.dart';

export 'scheme.dart';

/// Quiet gold, chosen by Amar on 2026-12-10: gold kept for the one main
/// action, the active state, alerts and the crest; outlines, links,
/// counters and icon discs in cream; lighter cards (fainter edge, softer
/// shadow, flatter fill). `--dart-define=LOOK_QUIET=false` shows the former
/// look in review builds.
const lookQuiet = bool.fromEnvironment('LOOK_QUIET', defaultValue: true);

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
  static Color get hero => Scheme.current.isDark ? card : ink;
  static Color get onHero => Scheme.current.isDark ? text : onInk;
  static Color get accentOnHero => Scheme.current.isDark ? accent : accentOnInk;

  /// Amber readable on an ink surface (the other look's amber).
  static Color get accentOnInk =>
      _s.isDark ? Scheme.ivoire.accent : Scheme.nuit.accent;
  static Color get inner => _s.inner;
  static Color get innerHigh => _s.innerHigh;
  static Color get border => _s.border;
  static Color get ink => _s.ink;
  static Color get onInk => _s.onInk;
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

  /// A soft wash of [c] on the current box (badges, chips, icon tiles).
  static Color soft(Color c, [double alpha = .12]) =>
      c.withValues(alpha: alpha);

  // ---- Older names, mapped ----
  /// Page background.
  static Color get night => _s.page;

  /// Deeper page (lobby TV, tooltips).
  static Color get midnight => _s.pageDeep;

  static Color get text => _s.text;
  static Color get muted => _s.muted;

  /// Main action and active state: ink by day, ivory by night.
  static Color get gold => _s.ink;
  static Color get goldLight => _s.inkHover;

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

  /// Ground of a sheet or window.
  static Color get fieldFocus =>
      Color.alphaBlend(fill.withValues(alpha: fill.a * .5), card);
  static Color get sheet => _s.sheet;

  /// Apple's grey fill of a second button; it darkens whatever it sits on.
  static Color get fill =>
      const Color(0xFF767680).withValues(alpha: _s.isDark ? .36 : .16);
  static Color get badge => _s.muted;
  static Color get link => _s.text;
  static Color get counter => _s.muted;
  static Color get boxOuter => _s.card;
  static Color get boxInner => _s.inner;
  static Color get boxInnerHigh => _s.innerHigh;
  static Color get shadow => _s.shadow;
}

/// Shadows: soft and low by day (Apple / Airbnb boxes), deeper by night.
abstract final class Elevation {
  static bool get _dark => Scheme.current.isDark;

  static List<BoxShadow> get card => _dark
      ? const [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ]
      // Apple-style: a crisp contact line under the edge and one soft,
      // tight shade (no wide grey halo, which smudged on phones; Amar,
      // 22 Dec).
      : const [
          BoxShadow(
            color: Color(0x1A1C1C1E),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
          BoxShadow(
            color: Color(0x241C1C1E),
            blurRadius: 20,
            offset: Offset(0, 8),
            spreadRadius: -6,
          ),
        ];

  /// A box inside a box: its own small shade, so it reads as a card and
  /// not as a grey patch.
  static List<BoxShadow> get inner => _dark
      ? const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x141C1C1E),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
          BoxShadow(
            color: Color(0x261C1C1E),
            blurRadius: 10,
            offset: Offset(0, 4),
            spreadRadius: -4,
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
  11, 13, 14, 15, 16, 18, 21, 24, 30, //
  26, 34, // phone titles, figures of the coloured boxes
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

abstract final class Fonts {
  /// Display serif for titles, times and names.
  static const serif = lookSansTitles ? 'InterDisplay' : 'EBGaramond';

  /// Interface text. Inter is the open font closest to Apple's SF Pro,
  /// whose licence does not allow it in an Android or web app; the
  /// Display cut above is for large sizes, as SF Pro Display is.
  static const sans = 'Inter';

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
  static const card = 24.0;
  static const chip = 999.0;
  static const field = 12.0;

  /// Buttons: rounded rectangles, as in the Ivoire & encre mockups.
  static const button = 12.0;

  /// Boxed look: the outer box, and the boxes inside it (outer radius
  /// minus the box padding, so the corners stay concentric).
  static const box = 24.0;
  static const inner = 16.0;

  /// Sheets and windows, and the small menus.
  static const sheet = 28.0;
  static const menu = 16.0;

  /// Boxes on phones.
  static const boxPhone = 22.0;
}

/// Minimum interactive size (accessibility).
const double kMinTouch = 44;
