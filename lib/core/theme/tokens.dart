import 'package:flutter/widgets.dart';

/// Quiet gold, chosen by Amar on 2026-12-10: gold kept for the one main
/// action, the active state, alerts and the crest; outlines, links,
/// counters and icon discs in cream; lighter cards (fainter edge, softer
/// shadow, flatter fill). `--dart-define=LOOK_QUIET=false` shows the former
/// look in review builds.
const lookQuiet = bool.fromEnvironment('LOOK_QUIET', defaultValue: true);

/// Design tokens of the "Nuit et lumière" direction (final mockups, Dec 2026).
///
/// Dark only, by decision of the product owner: there is no light mode.
abstract final class Palette {
  /// Base background, deep green-black.
  static const night = Color(0xFF0A2C22);

  /// Darker base used at night by the daylight engine.
  static const midnight = Color(0xFF03130E);

  /// Soft cream used for text. Never pure white, to limit glare.
  static const text = Color(0xFFF2EDE1);

  /// Secondary text.
  static const muted = Color(0xFFA9B8AF);

  /// Gold accent, also the primary button colour.
  static const gold = Color(0xFFD4B25A);

  /// Hover / pressed gold.
  static const goldLight = Color(0xFFE6C877);

  /// Overdue, refusal and urgent states only.
  static const alert = Color(0xFFF49A86); // 5:1 on cards

  /// Hairlines between rows and around unselected controls.
  static const line = Color(0x1AF2EDE1); // cream at 10 %

  /// Card borders.
  static const cardBorder = Color(0x2EF2EDE1); // cream at 18 %

  /// Border of secondary ("ghost") buttons.
  static const ghost = Color(0x59F2EDE1); // cream at 35 %

  /// Background of a selected row or chip.
  static const selected = Color(0x1FD4B25A); // gold at 12 %

  /// Inside of avatar rings.
  static const avatar = Color(0xFF123D2E);

  /// Input placeholder.
  static const placeholder = Color(0xFF9AAEA3); // 4.5:1 on cards

  /// Raised surfaces (cards, fields, bars): tonal layers instead of borders.
  /// Clearly lighter than the page (which stays deep at every hour, see
  /// kDaylightKeys) so cards read as objects lifted off the night.
  static const surface = Color(0xFF164535);
  static const surfaceHigh = Color(0xFF1D5040);
  static const surfaceLow = Color(0xFF113A2D);

  /// The lit top of a raised card (start of its gradient).
  static const surfaceTop = Color(0xFF1C4C3B);

  /// Hairline on raised surfaces: cream at 12 %, so card edges hold.
  static const stroke = lookQuiet ? Color(0x12F2EDE1) : Color(0x1FF2EDE1);

  /// Default tint of icon discs: gold, or soft cream in the quiet look.
  static const badge = lookQuiet ? Color(0xFFC9D3CD) : gold;

  /// Text links (« Tout voir », « Voir le rapport »).
  static const link = lookQuiet ? text : gold;

  /// Counters beside headings.
  static const counter = lookQuiet ? muted : goldLight;

  /// Boxed look, Apple's three layers: page, box, box inside the box.
  static const boxOuter = Color(0xFF0E3428);
  static const boxInner = Color(0xFF1B4B3B);
  static const boxInnerHigh = Color(0xFF1F5241);

  /// Soft drop shadow under raised surfaces.
  static const shadow = Color(0x66000000);
}

/// Shadows of the design: soft, long and low, like Airbnb cards at night.
abstract final class Elevation {
  static const card = lookQuiet
      ? [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ]
      : [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ];
  static const lifted = [
    BoxShadow(color: Color(0x66000000), blurRadius: 40, offset: Offset(0, 22)),
    BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
  ];
  static const bar = [
    BoxShadow(color: Color(0x80000000), blurRadius: 30, offset: Offset(0, 10)),
  ];

  /// Raised fill: a touch lighter at the top, like light from above.
  static const fill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: lookQuiet
        ? [Color(0xFF184736), Color(0xFF164535)]
        : [Palette.surfaceTop, Color(0xFF154334)],
  );
}

/// The only font sizes the app uses (see the TextTheme in app_theme.dart):
/// 11 label, 13 small, 14 body, 15 button, 16 title/body large, 18, 21 card
/// title, 24, 30 headline and big numbers, 38, 46, 72 display.
/// test/scale_test.dart fails on any other fontSize.
const typeScale = <double>[11, 13, 14, 15, 16, 18, 21, 24, 30, 38, 46, 72];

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
/// layers). Off until Amar picks it: `--dart-define=LOOK_BOXED=true`.
const lookBoxed = bool.fromEnvironment('LOOK_BOXED', defaultValue: false);

abstract final class Fonts {
  /// Display serif for titles, times and names.
  static const serif = lookSansTitles ? 'PlusJakartaSans' : 'EBGaramond';

  /// Interface text.
  static const sans = 'PlusJakartaSans';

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
  static const field = 16.0;

  /// Boxed look: the outer box, and the boxes inside it (outer radius
  /// minus the box padding, so the corners stay concentric).
  static const box = 28.0;
  static const inner = 16.0;
}

/// Minimum interactive size (accessibility).
const double kMinTouch = 44;
