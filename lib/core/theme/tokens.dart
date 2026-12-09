import 'package:flutter/widgets.dart';

/// Design tokens of the "Nuit et lumière" direction (final mockups, Dec 2026).
///
/// Dark only, by decision of the product owner: there is no light mode.
/// Design review only: `--dart-define=BG=ivory|grey` paints the page
/// background light while cards, buttons and the sidebar stay night green.
const pageTone = String.fromEnvironment('BG');
const lightPage = pageTone != '';

abstract final class Palette {
  /// The page background behind the cards.
  static const page = pageTone == 'grey'
      ? Color(0xFFEDEFEE)
      : pageTone == 'ivory'
      ? Color(0xFFF4F0E6)
      : night;

  /// Text and icons placed straight on the page (titles, section names).
  static const onPage = lightPage ? Color(0xFF0A2C22) : text;
  static const goldOnPage = lightPage ? Color(0xFF8A6A1C) : gold;
  static const onPageMuted = lightPage ? Color(0xFF55675E) : muted;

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
  static const alert = Color(0xFFE8806E);

  /// Hairlines between rows and around unselected controls.
  static const line = Color(0x1AF2EDE1); // cream at 10 %

  /// Card borders.
  static const cardBorder = Color(0x24F2EDE1); // cream at 14 %

  /// Border of secondary ("ghost") buttons.
  static const ghost = Color(0x59F2EDE1); // cream at 35 %

  /// Background of a selected row or chip.
  static const selected = Color(0x1FD4B25A); // gold at 12 %

  /// Inside of avatar rings.
  static const avatar = Color(0xFF123D2E);

  /// Input placeholder.
  static const placeholder = Color(0xFF7F948A);

  /// Raised surfaces (cards, fields, bars): tonal layers instead of borders.
  static const surface = Color(0xFF0F3529);
  static const surfaceHigh = Color(0xFF15402F);
  static const surfaceLow = Color(0xFF0B2C22);

  /// Hairline on raised surfaces: cream at 8 %.
  static const stroke = Color(0x14F2EDE1);

  /// Soft drop shadow under raised surfaces.
  static const shadow = Color(0x66000000);
}

/// Shadows of the design: soft, long and low, like Airbnb cards at night.
abstract final class Elevation {
  static const card = [
    BoxShadow(color: Color(0x4D000000), blurRadius: 28, offset: Offset(0, 14)),
    BoxShadow(color: Color(0x26000000), blurRadius: 6, offset: Offset(0, 2)),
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
    colors: [Color(0xF2143D30), Color(0xF20E3127)],
  );
}

/// The only font sizes the app uses (see the TextTheme in app_theme.dart):
/// 11 label, 13 small, 14 body, 15 button, 16 title/body large, 18, 21 card
/// title, 24, 30 headline and big numbers, 38, 46, 72 display.
/// test/scale_test.dart fails on any other fontSize.
const typeScale = <double>[11, 13, 14, 15, 16, 18, 21, 24, 30, 38, 46, 72];

abstract final class Fonts {
  /// Display serif for titles, times and names.
  static const serif = 'EBGaramond';

  /// Interface text.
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
  static const field = 16.0;
}

/// Minimum interactive size (accessibility).
const double kMinTouch = 44;
