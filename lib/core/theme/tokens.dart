import 'package:flutter/widgets.dart';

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
  static const alert = Color(0xFFE8806E);

  /// Hairlines between rows.
  static const line = Color(0x40D4B25A); // gold at 25 %

  /// Card borders.
  static const cardBorder = Color(0x59D4B25A); // gold at 35 %

  /// Border of secondary ("ghost") buttons.
  static const ghost = Color(0x59F2EDE1); // cream at 35 %

  /// Background of a selected row or chip.
  static const selected = Color(0x1FD4B25A); // gold at 12 %

  /// Inside of avatar rings.
  static const avatar = Color(0xFF123D2E);

  /// Input placeholder.
  static const placeholder = Color(0xFF7F948A);
}

abstract final class Fonts {
  /// Display serif for titles, times and names.
  static const serif = 'EBGaramond';

  /// Interface text.
  static const sans = 'Inter';

  /// Arabic text.
  static const arabic = 'NotoKufiArabic';
}

abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 40.0;
  static const xxl = 64.0;
}

abstract final class Radii {
  static const card = 28.0;
  static const chip = 12.0;
  static const field = 12.0;
}

/// Minimum interactive size (accessibility).
const double kMinTouch = 44;
