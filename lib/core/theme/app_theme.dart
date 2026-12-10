import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Builds the single (dark) theme of the app for a given locale.
///
/// French uses Plus Jakarta Sans for text and EB Garamond for display styles. Arabic
/// keeps the same Latin fonts and falls back to Noto Kufi Arabic for Arabic
/// letters, so a Latin name or a number looks the same in both interfaces.
/// Font features for the display serif: lining figures for times.
const serifFeatures = [FontFeature.liningFigures()];

ThemeData buildTheme(Locale locale) {
  final isArabic = locale.languageCode == 'ar';
  const body = Fonts.sans;
  // Arabic screens: Latin names and titles in the same sans as the rest,
  // not a serif next to Kufi (one voice per screen).
  final display = isArabic ? Fonts.sans : Fonts.serif;
  // The sans needs a little more weight than the serif at display sizes.
  final displayWeight = isArabic
      ? FontWeight.w500
      : lookSansTitles
      ? FontWeight.w500
      : FontWeight.w400;
  // A sans title is set a touch tighter, as display sans faces are.
  final displaySpacing = lookSansTitles && !isArabic ? -.3 : null;
  final fallback = isArabic ? const [Fonts.arabic] : null;

  // Lining, tabular figures everywhere: old-style digits
  // make times and PINs look like letters ("I8:36", "o").
  const figures = [FontFeature.liningFigures(), FontFeature.tabularFigures()];
  TextStyle t(
    String family,
    double size,
    FontWeight weight, {
    double? height,
    double? spacing,
    Color color = Palette.text,
  }) => TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
    color: color,
    fontFeatures: family == Fonts.serif ? serifFeatures : figures,
  );

  final textTheme = TextTheme(
    displayLarge: t(
      display,
      72,
      displayWeight,
      height: 1,
      spacing: displaySpacing,
    ),
    displayMedium: t(
      display,
      46,
      displayWeight,
      height: 1.05,
      spacing: displaySpacing,
    ),
    displaySmall: t(
      display,
      38,
      displayWeight,
      height: 1.1,
      spacing: displaySpacing,
    ),
    headlineMedium: t(
      display,
      30,
      displayWeight,
      height: 1.15,
      spacing: displaySpacing,
    ),
    headlineSmall: t(
      display,
      24,
      displayWeight,
      height: 1.2,
      spacing: displaySpacing,
    ),
    titleLarge: t(
      display,
      21,
      displayWeight,
      height: 1.2,
      spacing: displaySpacing,
    ),
    titleMedium: t(body, 16, FontWeight.w500),
    bodyLarge: t(body, 16, FontWeight.w400, height: 1.5),
    bodyMedium: t(body, 14, FontWeight.w400, height: 1.5),
    bodySmall: t(body, 13, FontWeight.w400, height: 1.4, color: Palette.muted),
    labelLarge: t(body, 15, FontWeight.w600),
    labelMedium: t(body, 13, FontWeight.w500),
    labelSmall: t(
      body,
      11,
      FontWeight.w600,
      spacing: isArabic ? 0 : 1.4,
      color: Palette.muted,
    ),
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
    fontFamilyFallback: fallback,
    textTheme: textTheme,
    dividerColor: Palette.line,
    splashFactory: InkSparkle.splashFactory,
    // Quiet look: text links in cream, gold stays for main actions.
    textButtonTheme: lookQuiet
        ? TextButtonThemeData(
            style: ButtonStyle(
              foregroundColor: const WidgetStatePropertyAll(Palette.text),
              textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
            ),
          )
        : null,
    // Keyboard focus on the web dashboard: a visible gold wash.
    focusColor: Palette.gold.withValues(alpha: .18),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.surface,
      hoverColor: Palette.surfaceHigh,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      labelStyle: textTheme.bodyMedium?.copyWith(color: Palette.muted),
      floatingLabelStyle: textTheme.bodyMedium?.copyWith(
        color: Palette.gold,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: textTheme.bodyMedium?.copyWith(color: Palette.placeholder),
      prefixIconColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.focused) ? Palette.gold : Palette.muted,
      ),
      suffixIconColor: Palette.muted,
      border: _field(Palette.stroke),
      enabledBorder: _field(Palette.stroke),
      focusedBorder: _field(Palette.gold, 1.6),
      errorBorder: _field(Palette.alert),
      focusedErrorBorder: _field(Palette.alert, 1.6),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Palette.surface,
      selectedColor: Palette.gold,
      side: const BorderSide(color: Palette.stroke),
      shape: const StadiumBorder(),
      labelStyle: textTheme.labelMedium,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.night : Palette.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? Palette.gold
            : Palette.surfaceHigh,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Palette.gold,
      inactiveTrackColor: Palette.surfaceHigh,
      thumbColor: Palette.goldLight,
      trackHeight: 6,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Palette.surfaceLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: Palette.stroke),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Palette.surfaceLow,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
    ),
    iconTheme: const IconThemeData(color: Palette.text, size: 22),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(Palette.text),
        overlayColor: WidgetStatePropertyAll(
          Palette.text.withValues(alpha: .08),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.surfaceHigh,
      contentTextStyle: textTheme.bodyMedium,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Palette.stroke),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: Palette.midnight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Palette.cardBorder),
      ),
      textStyle: textTheme.bodySmall?.copyWith(color: Palette.text),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: const Color(0xFF0B2D23),
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: const Color(0xFF0E3429),
      headerForegroundColor: Palette.text,
      dividerColor: Palette.line,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: const BorderSide(color: Palette.cardBorder),
      ),
      todayBorder: const BorderSide(color: Palette.gold),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: const Color(0xFF0B2D23),
      dialBackgroundColor: const Color(0x14FFFFFF),
      hourMinuteColor: const Color(0x14FFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: const BorderSide(color: Palette.cardBorder),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Palette.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 16,
      shadowColor: Colors.black,
      textStyle: textTheme.bodyMedium,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Palette.stroke),
      ),
    ),
    menuTheme: const MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(Color(0xFF0E3429)),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    // Slim gold rail: always there when a list overflows, so people see
    // there is more; it widens and brightens under the pointer.
    scrollbarTheme: ScrollbarThemeData(
      thumbVisibility: const WidgetStatePropertyAll(true),
      trackVisibility: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.hovered),
      ),
      thickness: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.hovered) || s.contains(WidgetState.dragged)
            ? 8
            : 4,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => lookQuiet
            ? Palette.text.withValues(
                alpha: s.contains(WidgetState.dragged)
                    ? .6
                    : s.contains(WidgetState.hovered)
                    ? .4
                    : .2,
              )
            : s.contains(WidgetState.dragged)
            ? Palette.gold
            : s.contains(WidgetState.hovered)
            ? Palette.gold.withValues(alpha: .75)
            : Palette.gold.withValues(alpha: .38),
      ),
      trackColor: WidgetStatePropertyAll(Palette.text.withValues(alpha: .05)),
      trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
      radius: const Radius.circular(999),
      crossAxisMargin: 2,
      mainAxisMargin: 6,
      minThumbLength: 36,
      interactive: true,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Palette.gold,
      selectionColor: Palette.selected,
    ),
  );
}

OutlineInputBorder _field(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.field),
      borderSide: BorderSide(color: color, width: width),
    );

/// Vertical lists keep the gold rail visible (themed above); sideways chip
/// rows only show it while they move, so they stay clean.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final bar = super.buildScrollbar(context, child, details);
    if (bar is! Scrollbar) return bar; // touch platforms: none
    final phone = MediaQuery.sizeOf(context).width < 600;
    final vertical = axisDirectionToAxis(details.direction) == Axis.vertical;
    if (phone || !vertical) {
      return Scrollbar(
        controller: details.controller,
        thumbVisibility: false,
        child: child,
      );
    }
    // The rail gets its own lane so it never sits on top of cards.
    return Scrollbar(
      controller: details.controller,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 14),
        child: child,
      ),
    );
  }
}
