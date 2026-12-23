import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Builds the theme of the app for a locale and a [Scheme] (ivory or ink).
///
/// French uses Inter for text and Inter Display for titles. Arabic
/// keeps the same Latin fonts and falls back to Noto Kufi Arabic for Arabic
/// letters, so a Latin name or a number looks the same in both interfaces.
/// Font features for the display serif: lining figures for times.
const serifFeatures = [FontFeature.liningFigures()];

ThemeData buildTheme(Locale locale, [Scheme? look]) {
  final sc = look ?? Scheme.current;
  final isArabic = locale.languageCode == 'ar';
  const body = Fonts.sans;
  // Arabic screens: Latin names and titles in the same sans as the rest,
  // not a serif next to Kufi (one voice per screen).
  final display = isArabic ? Fonts.sans : Fonts.serif;
  // The sans needs a little more weight than the serif at display sizes.
  // Ivoire & encre: titles in a firm w600 (mockups), Arabic a touch
  // lighter since Kufi letters are heavier.
  final displayWeight = isArabic
      ? FontWeight.w600
      : lookSansTitles
      ? FontWeight.w600
      : FontWeight.w400;
  // A sans title is set a touch tighter, as display sans faces are.
  final displaySpacing = lookSansTitles && !isArabic ? -.5 : null;
  // Mockups: big titles in a calm w500, section and card titles w600.
  final bigWeight = isArabic ? FontWeight.w600 : FontWeight.w500;
  // Arabic names keep their letters on a French screen too.
  const fallback = [Fonts.arabic];

  // Lining figures: old-style digits make times look like letters. Tabular
  // ones only where a column asks for them: in Inter they also widen every
  // hyphen, point and bracket (« rendez - vous »).
  const figures = [FontFeature.liningFigures()];
  TextStyle t(
    String family,
    double size,
    FontWeight weight, {
    double? height,
    double? spacing,
    Color? color,
  }) => TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: size,
    fontWeight: weight,
    height: height,
    // The air of a line is shared above and below it, as on the web.
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: spacing,
    color: color ?? Palette.text,
    fontFeatures: family == Fonts.serif ? serifFeatures : figures,
  );

  // The web's line, where a text asks for no other.
  final line = isArabic ? 1.6 : 1.45;
  final textTheme = TextTheme(
    displayLarge: t(display, 72, bigWeight, height: 1, spacing: displaySpacing),
    displayMedium: t(
      display,
      46,
      bigWeight,
      height: 1.05,
      spacing: displaySpacing,
    ),
    displaySmall: t(
      display,
      38,
      isArabic ? FontWeight.w600 : FontWeight.w700,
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
      21,
      displayWeight,
      height: 1.2,
      spacing: displaySpacing,
    ),
    titleLarge: t(
      display,
      17,
      displayWeight,
      height: 1.25,
      spacing: isArabic ? null : -.2,
    ),
    // One tracking for all running text, as the web page has; without it,
    // Material adds its own looser one.
    titleMedium: t(
      body,
      16,
      FontWeight.w600,
      height: line,
      spacing: isArabic ? 0 : -.24,
    ),
    titleSmall: t(
      body,
      14,
      FontWeight.w500,
      height: line,
      spacing: isArabic ? 0 : -.24,
    ),
    bodyLarge: t(
      body,
      16,
      FontWeight.w400,
      height: line,
      spacing: isArabic ? 0 : -.24,
    ),
    bodyMedium: t(
      body,
      14,
      FontWeight.w400,
      height: line,
      spacing: isArabic ? 0 : -.24,
    ),
    bodySmall: t(
      body,
      13,
      FontWeight.w400,
      height: line,
      color: Palette.muted,
      spacing: isArabic ? 0 : -.24,
    ),
    labelLarge: t(body, 15, FontWeight.w600, spacing: isArabic ? 0 : -.24),
    labelMedium: t(body, 13, FontWeight.w500, spacing: isArabic ? 0 : -.24),
    labelSmall: t(
      body,
      11,
      FontWeight.w700,
      height: 1.4,
      spacing: isArabic ? 0 : 1.1,
      color: Palette.muted,
    ),
  );

  final scheme = ColorScheme(
    brightness: sc.brightness,
    primary: Palette.ink,
    onPrimary: Palette.onInk,
    secondary: sc.accent,
    onSecondary: sc.onInk,
    surface: sc.page,
    onSurface: sc.text,
    surfaceContainerLowest: sc.card,
    surfaceContainerLow: sc.card,
    surfaceContainer: sc.card,
    surfaceContainerHigh: sc.inner,
    surfaceContainerHighest: sc.innerHigh,
    error: sc.urgent,
    onError: sc.onInk,
    outline: sc.border,
    outlineVariant: sc.line,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: sc.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.night,
    // The same sizes on phones, tablets and the web.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    fontFamily: body,
    fontFamilyFallback: fallback,
    textTheme: textTheme,
    dividerColor: Palette.line,
    // Apple's touch: the row greys at once under the finger, no ripple.
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Palette.text.withValues(alpha: .07),
    hoverColor: Palette.text.withValues(alpha: .04),
    // Quiet look: text links in cream, gold stays for main actions.
    textButtonTheme: lookQuiet
        ? TextButtonThemeData(
            style: ButtonStyle(
              foregroundColor: WidgetStatePropertyAll(Palette.link),
              textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
            ),
          )
        : null,
    // Keyboard focus on the web dashboard: a visible grey wash.
    focusColor: Palette.text.withValues(alpha: .1),
    // Fields: white, a hairline frame that turns ink on focus (the frame
    // change is animated by the decorator), 48–50 px high, as on iOS.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.card,
      hoverColor: Palette.inner.withValues(alpha: .5),
      isDense: false,
      contentPadding: const EdgeInsets.fromLTRB(13, 16, 13, 11),
      labelStyle: textTheme.bodyLarge?.copyWith(
        fontSize: 13 * 1.18,
        fontWeight: FontWeight.w500,
        color: Palette.muted,
      ),
      // Drawn at three quarters: 13 over a value at 16.
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (s) => textTheme.bodyLarge!.copyWith(
          fontSize: 13 / .75,
          fontWeight: FontWeight.w500,
          color: s.contains(WidgetState.error)
              ? Palette.urgent
              : s.contains(WidgetState.focused)
              ? Palette.text
              : Palette.muted,
        ),
      ),
      hintStyle: textTheme.bodyLarge?.copyWith(color: Palette.placeholder),
      prefixIconColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.focused) ? Palette.text : Palette.muted,
      ),
      suffixIconColor: Palette.muted,
      border: _field(Palette.fieldEdge),
      enabledBorder: _field(Palette.fieldEdge),
      focusedBorder: _field(Palette.gold, 1.5),
      errorBorder: _field(Palette.urgent),
      focusedErrorBorder: _field(Palette.urgent, 1.5),
      errorStyle: textTheme.bodySmall?.copyWith(color: Palette.urgent),
    ),
    // A chosen chip is ink with light words (they were ink on ink).
    chipTheme: ChipThemeData(
      backgroundColor: Palette.card,
      selectedColor: Palette.ink,
      checkmarkColor: Palette.onInk,
      // By night a hairline, as around every white box.
      side: sc.isDark
          ? WidgetStateBorderSide.resolveWith(
              (s) => s.contains(WidgetState.selected)
                  ? BorderSide.none
                  : BorderSide(color: Palette.boxEdge),
            )
          : BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: textTheme.labelMedium?.copyWith(
        color: WidgetStateColor.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? Palette.onInk : Palette.text,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    ),
    // Apple's switch: a white knob on a track that turns ink; the track
    // stays dark enough to be seen when off.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.onInk : Palette.card,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? Palette.ink
            : Palette.placeholder,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      // One size of knob, on or off.
      thumbIcon: const WidgetStatePropertyAll(Icon(null)),
    ),
    sliderTheme: SliderThemeData(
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
        side: BorderSide(color: Palette.stroke),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Palette.surfaceLow,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
    ),
    iconTheme: IconThemeData(color: Palette.text, size: 22),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(Palette.text),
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
        side: BorderSide(color: Palette.stroke),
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
      backgroundColor: sc.card,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: sc.inner,
      headerForegroundColor: Palette.text,
      dividerColor: Palette.line,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: Palette.cardBorder),
      ),
      todayBorder: BorderSide(color: Palette.gold),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: sc.card,
      dialBackgroundColor: sc.inner,
      hourMinuteColor: sc.inner,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: Palette.cardBorder),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Palette.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 16,
      shadowColor: sc.shadow,
      textStyle: textTheme.bodyMedium,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Palette.stroke),
      ),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(sc.card),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: Palette.gold,
      selectionColor: Palette.selected,
    ),
  );
}

InputBorder _field(Color color, [double width = 1]) => CellBorder(
  borderSide: BorderSide(color: color, width: width),
);

/// The frame of a field drawn as one of Apple's cells: its label sits
/// inside, small above the value, and never cuts the line.
class CellBorder extends InputBorder {
  const CellBorder({super.borderSide, this.radius = Radii.field});
  final double radius;

  @override
  bool get isOutline => false;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  RRect _shape(Rect r) => RRect.fromRectAndRadius(r, Radius.circular(radius));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_shape(rect).deflate(borderSide.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_shape(rect));

  @override
  CellBorder copyWith({BorderSide? borderSide}) =>
      CellBorder(borderSide: borderSide ?? this.borderSide, radius: radius);

  @override
  CellBorder scale(double t) =>
      CellBorder(borderSide: borderSide.scale(t), radius: radius * t);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is CellBorder
      ? CellBorder(
          borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
          radius: radius,
        )
      : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is CellBorder
      ? CellBorder(
          borderSide: BorderSide.lerp(borderSide, b.borderSide, t),
          radius: b.radius,
        )
      : super.lerpTo(b, t);

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style == BorderStyle.none) return;
    canvas.drawRRect(
      _shape(rect).deflate(borderSide.width / 2),
      borderSide.toPaint(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CellBorder &&
      other.borderSide == borderSide &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(borderSide, radius);
}

/// How every page and window scrolls, with one bar for all of them: a thin
/// rounded thumb over the content, there while the list moves, gone after.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior({this.outside = false});

  /// On a page the thumb runs in the margin, never over the white boxes.
  final bool outside;

  /// Pages stretch past their end and spring back, on every device.
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Rows of chips and cards scroll sideways without a bar.
    if (axisDirectionToAxis(details.direction) == Axis.horizontal) {
      return child;
    }
    final touch = switch (getPlatform(context)) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => true,
      _ => false,
    };
    return RawScrollbar(
      controller: details.controller,
      thumbVisibility: false,
      interactive: !touch,
      thickness: touch ? 3 : 6,
      radius: const Radius.circular(99),
      thumbColor: Palette.text.withValues(alpha: .32),
      crossAxisMargin: outside ? -10 : 3,
      mainAxisMargin: outside ? 3 : 10,
      minThumbLength: 36,
      fadeDuration: const Duration(milliseconds: 250),
      timeToFade: const Duration(milliseconds: 700),
      // A list inside the page keeps its own bar inside.
      child: outside
          ? ScrollConfiguration(
              behavior: const AppScrollBehavior(),
              child: child,
            )
          : child,
    );
  }

  @override
  bool shouldNotify(AppScrollBehavior oldDelegate) =>
      outside != oldDelegate.outside;
}

/// The theme of an Arabic screen, whose letters are never spaced.
bool _onArabic(TextTheme t) => t.labelLarge?.letterSpacing == 0;

/// Phones: Apple's calmer sizes. Lists read at 15 and 13, buttons at 14,
/// titles at 26 at most; tablets and desktops keep the larger set.
ThemeData phoneTheme(ThemeData base) {
  final t = base.textTheme;
  // Each size in the cut Inter draws for it, as browsers choose on the web.
  final latin = t.bodyMedium?.fontFamily == Fonts.sans;
  final title = latin ? Fonts.title : null;
  final body = latin ? Fonts.sans : null;
  // Arabic screens keep their letters apart, Latin names in them too.
  double? track(double v) => !latin
      ? null
      : _onArabic(t)
      ? 0
      : v;
  final tight = track(-.22);
  return base.copyWith(
    textTheme: t.copyWith(
      displaySmall: t.displaySmall?.copyWith(fontSize: 26, fontFamily: title),
      headlineMedium: t.headlineMedium?.copyWith(
        fontSize: 24,
        fontFamily: title,
        letterSpacing: track(-.42),
      ),
      headlineSmall: t.headlineSmall?.copyWith(
        fontSize: 18,
        fontFamily: body,
        letterSpacing: track(-.33),
      ),
      titleLarge: t.titleLarge?.copyWith(
        fontSize: 15,
        fontFamily: body,
        letterSpacing: track(-.28),
      ),
      titleMedium: t.titleMedium?.copyWith(fontSize: 15, letterSpacing: tight),
      titleSmall: t.titleSmall?.copyWith(fontSize: 13, letterSpacing: tight),
      bodyLarge: t.bodyLarge?.copyWith(fontSize: 15, letterSpacing: tight),
      bodyMedium: t.bodyMedium?.copyWith(letterSpacing: tight),
      bodySmall: t.bodySmall?.copyWith(letterSpacing: tight),
      labelLarge: t.labelLarge?.copyWith(fontSize: 14, letterSpacing: tight),
      labelMedium: t.labelMedium?.copyWith(letterSpacing: tight),
    ),
  );
}

/// Tablets and desktops: the smaller titles in the cut Inter draws for their
/// size, each tracked as on the web; [factor] is the room of larger letters.
ThemeData wideTheme(ThemeData given, {double factor = 1}) {
  // A written line is taller here than on a phone, the field is not.
  final base = given.copyWith(
    inputDecorationTheme: given.inputDecorationTheme.copyWith(
      contentPadding: factor == 1
          ? const EdgeInsets.fromLTRB(13, 15, 13, 9.9)
          : const EdgeInsets.fromLTRB(13, 13.7, 13, 8.6),
    ),
  );
  final t = base.textTheme;
  if (t.bodyMedium?.fontFamily != Fonts.sans || _onArabic(t)) return base;
  final set = t.copyWith(
    displaySmall: t.displaySmall?.copyWith(letterSpacing: -.76),
    headlineSmall: t.headlineSmall?.copyWith(
      fontFamily: Fonts.sans,
      letterSpacing: -.42,
    ),
    titleLarge: t.titleLarge?.copyWith(
      fontFamily: Fonts.sans,
      letterSpacing: -.34,
    ),
  );
  return base.copyWith(
    // Larger letters stand a little closer, see [titleTracking].
    textTheme: factor == 1
        ? set
        : set.apply(letterSpacingFactor: factor, letterSpacingDelta: -.08),
  );
}

/// Letters on a phone. One size suits 393 points, so a narrower screen
/// takes up to 8 % off, never going under 11. The person's own text size
/// counts from a real step up: phones often come set 10 to 20 % larger,
/// which only wraps titles and which no browser follows; from there it grows
/// to reach the full setting at 1.3, and follows it exactly beyond.
class PhoneTextScaler extends TextScaler {
  const PhoneTextScaler(this.user, this.factor);
  final TextScaler user;
  final double factor;

  static TextScaler of(TextScaler user, double width) =>
      PhoneTextScaler(user, (width / 393).clamp(.92, 1.0));

  static double _step(double asked) => asked <= 1 || asked >= 1.3
      ? asked
      : asked <= 1.2
      ? 1
      : 1 + (asked - 1.2) * 3;

  @override
  double scale(double fontSize) {
    if (fontSize <= 0) return fontSize;
    final fitted = fontSize * factor;
    final size = fitted < 11 ? (fontSize < 11 ? fontSize : 11.0) : fitted;
    return size * _step(user.scale(size) / size);
  }

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => _step(user.textScaleFactor) * factor;

  @override
  bool operator ==(Object other) =>
      other is PhoneTextScaler && other.user == user && other.factor == factor;

  @override
  int get hashCode => Object.hash(user, factor);
}
