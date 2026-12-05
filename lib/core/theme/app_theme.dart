import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Builds the single (dark) theme of the app for a given locale.
///
/// Arabic uses Noto Kufi Arabic for all text; French uses Inter for text and
/// EB Garamond for display styles.
/// Font features for the display serif: lining figures for times.
const serifFeatures = [FontFeature.liningFigures()];

ThemeData buildTheme(Locale locale) {
  final isArabic = locale.languageCode == 'ar';
  final body = isArabic ? Fonts.arabic : Fonts.sans;
  final display = isArabic ? Fonts.arabic : Fonts.serif;

  // Lining, tabular figures everywhere: old-style digits
  // make times and PINs look like letters ("I8:36", "o").
  const figures = [FontFeature.liningFigures(), FontFeature.tabularFigures()];
  TextStyle t(String family, double size, FontWeight weight, {double? height, double? spacing, Color color = Palette.text}) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
    color: color,
    fontFeatures: family == Fonts.serif ? serifFeatures : figures,
  );

  final textTheme = TextTheme(
    displayLarge: t(display, 72, FontWeight.w400, height: 1),
    displayMedium: t(display, 46, FontWeight.w400, height: 1.05),
    displaySmall: t(display, 38, FontWeight.w400, height: 1.1),
    headlineMedium: t(display, 30, FontWeight.w400, height: 1.15),
    headlineSmall: t(display, 24, FontWeight.w400, height: 1.2),
    titleLarge: t(display, 21, FontWeight.w400, height: 1.2),
    titleMedium: t(body, 16, FontWeight.w500),
    bodyLarge: t(body, 16, FontWeight.w400, height: 1.5),
    bodyMedium: t(body, 14, FontWeight.w400, height: 1.5),
    bodySmall: t(body, 13, FontWeight.w400, height: 1.4, color: Palette.muted),
    labelLarge: t(body, 15, FontWeight.w600),
    labelMedium: t(body, 13, FontWeight.w500),
    labelSmall: t(body, 11, FontWeight.w600, spacing: isArabic ? 0 : 1.4, color: Palette.muted),
  );

  final scheme = const ColorScheme.dark(
    primary: Palette.gold,
    onPrimary: Palette.night,
    secondary: Palette.goldLight,
    onSecondary: Palette.night,
    surface: Palette.night,
    onSurface: Palette.text,
    error: Palette.alert,
    onError: Palette.night,
    outline: Palette.cardBorder,
    outlineVariant: Palette.line,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.night,
    fontFamily: body,
    textTheme: textTheme,
    dividerColor: Palette.line,
    splashFactory: InkSparkle.splashFactory,
    inputDecorationTheme: InputDecorationTheme(
      labelStyle: textTheme.bodySmall,
      hintStyle: textTheme.bodyMedium?.copyWith(color: Palette.placeholder),
      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Palette.cardBorder)),
      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Palette.gold, width: 1.5)),
      errorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Palette.alert)),
    ),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: Palette.gold, selectionColor: Palette.selected),
  );
}
