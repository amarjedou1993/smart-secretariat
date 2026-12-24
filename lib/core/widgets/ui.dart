import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../theme/app_icons.dart';
import '../theme/tokens.dart';
import 'modal.dart' show isPhoneWidth, isRoomyScreen;
import 'boxes.dart';
export 'boxes.dart';
export 'segmented.dart';
export 'focus_halo.dart';

/// Round portrait in a white rim. Shows [initials] on an ink disc until a
/// photo is available. (The name stays from the former gold ring.)
class GoldAvatar extends StatelessWidget {
  const GoldAvatar({
    super.key,
    required this.initials,
    this.size = 48,
    this.letters = 13,
    this.photo,
    this.semanticLabel,
  });

  final String initials;
  final double size;

  /// Of the initials: the same on every portrait of a list.
  final double letters;
  final ImageProvider? photo;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    // Without a label the portrait is decoration: it adds nothing for a
    // screen reader and must not become its own (tiny) tap target.
    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      excludeSemantics: semanticLabel == null,
      child: SizedBox(
        width: size,
        height: size,
        child: ClipOval(
          child: photo != null
              ? Image(
                  image: photo!,
                  fit: BoxFit.cover,
                  // Faces sit in the upper part of a portrait.
                  alignment: const Alignment(0, -.4),
                  gaplessPlayback: true,
                )
              : ColoredBox(
                  color: Palette.portrait,
                  child: Center(
                    child: Text(
                      initials,
                      style: TextStyle(
                        fontFamily: Fonts.sans,
                        fontSize: letters,
                        fontWeight: FontWeight.w700,
                        color: BoxTone.onFill,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// [gold] is the page's main action, [ghost] and [outline] a second one (soft
/// blue), [soft] one among many in a list (grey).
enum PillKind { gold, ghost, outline, soft, danger }

/// Under a window's main answer the others are grey: one blue button at a
/// time says what is expected.
class QuietButtons extends InheritedWidget {
  const QuietButtons({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<QuietButtons>() != null;

  @override
  bool updateShouldNotify(QuietButtons oldWidget) => false;
}

/// The rounded button of the design. Gold = primary action.
class PillButton extends StatefulWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = PillKind.gold,
    this.height = 52,
    this.expand = false,
    this.icon,
    this.busy = false,
    this.fontSize,
  });

  /// Letters of another size than usual.
  final double? fontSize;
  final String label;
  final VoidCallback? onPressed;

  /// At work on the last tap: it keeps its colours, a small wheel turns in
  /// place of its icon, and no tap counts until it is done.
  final bool busy;
  final PillKind kind;
  final double height;
  final bool expand;
  final Widget? icon;

  @override
  State<PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<PillButton> {
  final _states = WidgetStatesController();

  @override
  void initState() {
    super.initState();
    // The button may report a state while the tree is being built (it was
    // disabled, say): redraw after that frame rather than during it.
    _states.addListener(() {
      if (!mounted) return;
      if (SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() {});
        });
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  String get label => widget.label;
  VoidCallback? get onPressed => widget.busy ? null : widget.onPressed;
  PillKind get kind => widget.kind;
  double get height => widget.height;
  bool get expand => widget.expand;
  bool get busy => widget.busy;

  @override
  Widget build(BuildContext context) {
    // A button is 48 high at most; only the one that closes a window,
    // across its whole foot, keeps 52.
    // A big tablet draws them a little taller.
    final height = expand
        ? (isRoomyScreen(context) && this.height == 48 ? 50.0 : this.height)
        : isRoomyScreen(context) && this.height >= 44
        ? 50.0
        : this.height == 52
        ? 48.0
        : this.height;
    final (bg, fg) = switch (kind) {
      PillKind.gold => (Palette.ink, Palette.onInk),
      PillKind.ghost || PillKind.outline when QuietButtons.of(context) => (
        Palette.innerHigh,
        Palette.text,
      ),
      PillKind.ghost || PillKind.outline => (Palette.tintSoft, Palette.link),
      PillKind.danger => (Palette.urgentSoft, Palette.urgent),
      PillKind.soft => (Palette.innerHigh, Palette.text),
    };
    final icon = busy ? ButtonWheel(color: fg) : widget.icon;
    final style = ButtonStyle(
      // Background and letters change together: fading apart, they left dark
      // letters on the blue for a moment.
      animationDuration: Duration.zero,
      minimumSize: WidgetStatePropertyAll(
        Size(expand ? double.infinity : kMinTouch, height),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 22),
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) && !busy
            ? (kind == PillKind.gold
                  ? Palette.innerHigh
                  : bg.withValues(alpha: bg.a * .4))
            : (s.contains(WidgetState.pressed) && kind == PillKind.gold
                  ? Palette.goldLight
                  : bg),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) && !busy ? Palette.muted : fg,
      ),
      overlayColor: WidgetStatePropertyAll(fg.withValues(alpha: .08)),
      // Rounded rectangles (Apple / Airbnb), not pills.
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            height >= 48 ? Radii.button : Radii.button - 2,
          ),
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: widget.fontSize ?? (isPhoneWidth(context) ? 14 : 15),
        ),
      ),
      elevation: const WidgetStatePropertyAll(0),
    );
    // A button label never wraps nor ends in « … »: a long one shrinks a
    // little instead (« Enregistrer un visiteur » in a phone's half-width
    // action bar), with or without its icon.
    final child = icon == null
        ? FittedBox(
            fit: BoxFit.scaleDown,
            child: Seat(
              upright: height < 40 ? 1.4 : .6,
              big: 1,
              child: Text(label, maxLines: 1, softWrap: false),
            ),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 18 in every button, whatever the page asked for.
                switch (icon) {
                  Icon(:final icon?) => Icon(icon, size: 18),
                  final other => other,
                },
                const SizedBox(width: 8),
                Seat(
                  upright: height < 40 ? 1.4 : .6,
                  big: 1,
                  child: Text(label, maxLines: 1, softWrap: false),
                ),
              ],
            ),
          );
    // Feel: a primary button lifts a pixel with a soft shadow on hover and
    // gives a little under the finger; all still when motion is reduced.
    final still = MediaQuery.disableAnimationsOf(context);
    final on = onPressed != null;
    final hover = on && _states.value.contains(WidgetState.hovered);
    final down = on && _states.value.contains(WidgetState.pressed);
    const t = Duration(milliseconds: 180);
    final radius = BorderRadius.circular(
      height >= 48 ? Radii.button : Radii.button - 2,
    );
    return AnimatedScale(
      scale: down && !still ? .98 : 1,
      duration: still ? Duration.zero : const Duration(milliseconds: 120),
      curve: Motion.out,
      child: AnimatedSlide(
        offset: Offset(0, hover && !down && !still ? -1 / height : 0),
        duration: still ? Duration.zero : t,
        curve: Motion.out,
        child: AnimatedContainer(
          duration: still ? Duration.zero : t,
          curve: Motion.out,
          decoration: BoxDecoration(borderRadius: radius),
          child: TextButton(
            onPressed: onPressed,
            style: style,
            statesController: _states,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The small wheel of a button at work, in the colour of its letters.
class ButtonWheel extends StatelessWidget {
  const ButtonWheel({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 18,
    child: Center(
      child: SizedBox.square(
        dimension: 16,
        child: CircularProgressIndicator(strokeWidth: 2, color: color),
      ),
    ),
  );
}

/// The card of the design: a raised tonal surface with a soft shadow and a
/// hairline of light. [highlight] adds a gold edge and glow (the focal card).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.xl),
    this.highlight = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    // No backdrop blur: on tablets each blur costs a full extra pass.
    if (lookBoxed) {
      return DecoratedBox(
        decoration: cardDecoration(
          context,
          // Ivoire: the hero box stands out by its place and size, not
          // by a coloured frame (as in the mockups).
          borderColor: null,
          borderWidth: 1,
        ),
        child: BoxLevel.inside(
          context,
          Padding(padding: padding, child: child),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(
          color: highlight
              ? Palette.gold.withValues(alpha: lookQuiet ? .35 : .7)
              : Palette.stroke,
          width: highlight ? 1.2 : 1,
        ),
        gradient: Elevation.fill,
        boxShadow: highlight && !lookQuiet
            ? [
                ...Elevation.card,
                BoxShadow(
                  color: Palette.gold.withValues(alpha: .14),
                  blurRadius: 36,
                ),
              ]
            : Elevation.card,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Makes anything tappable with the feel of the best consumer apps: it sinks
/// slightly while pressed and lifts a little under the mouse.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.radius = Radii.card,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: enabled,
      label: widget.semanticLabel,
      // Reachable with Tab and opened with Enter or Space on the web
      // dashboard, with a gold ring while focused.
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowHoverHighlight: (v) => setState(() => _hover = v),
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _down = true) : null,
          onTapCancel: () => setState(() => _down = false),
          onTapUp: enabled ? (_) => setState(() => _down = false) : null,
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _down && !still ? .965 : 1,
            duration: Duration(milliseconds: 140),
            curve: Curves.easeOut,
            child: AnimatedSlide(
              offset: _hover && enabled && !still
                  ? Offset(0, -.012)
                  : Offset.zero,
              duration: Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: _focus
                  ? DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(widget.radius),
                        border: Border.all(color: Palette.gold, width: 2),
                      ),
                      child: widget.child,
                    )
                  : widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Round icon on a soft tinted disc, used at the head of cards and rows.
class IconBadge extends StatelessWidget {
  const IconBadge(
    this.icon, {
    super.key,
    this._color,
    this.size = 44,
    this.iconSize,
  });

  final IconData icon;
  final Color? _color;
  Color get color => _color ?? Palette.badge;
  final double size;

  /// Half the tile, unless said.
  final double? iconSize;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    // Ivoire: a soft squircle tile, tinted by its colour, no ring.
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .3),
      color: Palette.soft(color),
    ),
    child: Icon(icon, size: iconSize ?? size * .5, color: color),
  );
}

/// Small uppercase label above a section ("PROGRAMME", "À VALIDER").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final style = Theme.of(context).textTheme.labelSmall!
        .copyWith(color: color);
    return Semantics(
      header: true,
      child: Text(isArabic ? text : text.toUpperCase(), style: style),
    );
  }
}

/// The app's sign in Ivoire: an « S » on an ink squircle (mockups).
class AppMonogram extends StatelessWidget {
  const AppMonogram({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Palette.brand,
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: Text(
        'S',
        style: TextStyle(
          fontFamily: Fonts.sans,
          fontSize: size * .45,
          fontWeight: FontWeight.w700,
          height: 1,
          color: Palette.onBrand,
        ),
      ),
    ),
  );
}

/// The app's own crest: crescent, star and two palm branches inside gold
/// rings, inspired by (not copied from) the national seal. The full crest is
/// drawn from 40 px up; smaller sizes keep only the crescent and star.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 30, this._color});

  final double size;
  final Color? _color;
  Color get color => _color ?? Palette.gold;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(color, crest: size >= 40),
      ),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color, {required this.crest});
  final Color color;
  final bool crest;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn in a 1024 box, like tool/brand/make_logo.py.
    canvas.scale(size.width / 1024);
    const c = Offset(512, 512);
    final k = crest ? 1.0 : 1.55;
    final gold = Paint()
      ..isAntiAlias = true
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(color, Colors.white, .45)!,
          color,
          Color.lerp(color, Colors.black, .3)!,
        ],
        stops: const [0, .45, 1],
      ).createShader(const Rect.fromLTWH(0, 0, 1024, 1024));
    if (crest) {
      final ring = Paint()
        ..shader = gold.shader
        ..style = PaintingStyle.stroke;
      canvas
        ..drawCircle(c, 392, ring..strokeWidth = 10)
        ..drawCircle(
          c,
          334,
          Paint()
            ..color = color.withValues(alpha: .5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
      _palms(canvas, c, gold);
    }
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(
        Rect.fromCircle(center: c + Offset(0, 30 * k), radius: 205 * k),
      ),
      Path()..addOval(
        Rect.fromCircle(center: c + Offset(0, -20 * k), radius: 190 * k),
      ),
    );
    final star = Path();
    final sc = c + Offset(0, -28 * k);
    for (var i = 0; i < 10; i++) {
      final r = (i.isEven ? 98 : 39) * k;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = sc + Offset(math.cos(a) * r, math.sin(a) * r);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas
      ..drawPath(crescent, gold)
      ..drawPath(star, gold);
  }

  void _palms(Canvas canvas, Offset c, Paint gold) {
    const r = 286.0, n = 9, start = 100.0, end = 222.0;
    final stem = Paint()
      ..shader = gold.shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    for (final side in const [-1, 1]) {
      final spine = Path();
      for (var i = 0; i <= n; i++) {
        final t = start + (end - start) * i / n;
        final ang = (side < 0 ? t : 180 - t) * math.pi / 180;
        final p = c + Offset(r * math.cos(ang), r * math.sin(ang));
        i == 0 ? spine.moveTo(p.dx, p.dy) : spine.lineTo(p.dx, p.dy);
        if (i == 0) continue;
        final kk = 1 - i / (n + 2);
        final len = 58 * (.55 + .45 * kk), w = 17 * (.6 + .4 * kk);
        final tx = -math.sin(ang) * (side < 0 ? -1 : 1);
        final ty = math.cos(ang) * (side < 0 ? -1 : 1);
        final base = math.atan2(ty, tx) * 180 / math.pi;
        for (final off in const [38.0, -38.0]) {
          final rot = (base + off * (side < 0 ? 1 : -1) * -1) * math.pi / 180;
          final o = p + Offset(math.cos(rot), math.sin(rot)) * len * .45;
          canvas
            ..save()
            ..translate(o.dx, o.dy)
            ..rotate(rot)
            ..drawOval(
              Rect.fromCenter(center: Offset.zero, width: len, height: w),
              gold,
            )
            ..restore();
        }
      }
      canvas.drawPath(spine, stem);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.color != color || old.crest != crest;
}

/// Large rounded portrait, like a listing photo. Until a real photo exists it
/// shows the initials on a soft tone picked from the name, so every card of
/// the directory looks different but belongs to the same family.
class PersonPortrait extends StatelessWidget {
  const PersonPortrait({
    super.key,
    required this.name,
    required this.initials,
    this.photo,
    this.radius = 22,
    this.initialsAlignment = Alignment.center,
    this.child,
  });

  /// Where the initials sit (raised when text is overlaid at the bottom).
  final Alignment initialsAlignment;

  final String name;
  final String initials;
  final ImageProvider? photo;
  final double radius;

  /// Drawn over the bottom of the portrait (a pill, a badge).
  final Widget? child;

  /// Soft tones picked from the name (fill, initials), from the scheme.
  static List<(Color, Color)> get _tones => [
    (Palette.okSoft, Palette.ok),
    (Palette.infoSoft, Palette.info),
    (Palette.accentSoft, Palette.accent),
    (Palette.soft(Palette.violet, .14), Palette.violet),
    (Palette.inner, Palette.text),
    (Palette.urgentSoft, Palette.urgent),
  ];

  @override
  Widget build(BuildContext context) {
    final tone =
        _tones[name.codeUnits.fold(0, (a, b) => a + b) % _tones.length];
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photo != null)
            Image(
              image: photo!,
              fit: BoxFit.cover,
              // Faces sit in the upper part of a portrait.
              alignment: const Alignment(0, -.4),
              gaplessPlayback: true,
            )
          else ...[
            ColoredBox(color: tone.$1),
            LayoutBuilder(
              builder: (context, box) => Align(
                alignment: initialsAlignment,
                child: Text(
                  initials,
                  style: TextStyle(
                    fontFamily: Fonts.sans,
                    fontSize: box.biggest.shortestSide * .3,
                    fontWeight: FontWeight.w700,
                    color: tone.$2,
                    height: 1,
                  ),
                ),
              ),
            ),
          ],
          // Bottom shade so overlaid text stays readable on any photo.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0),
                  Colors.black.withValues(alpha: photo != null ? .55 : .06),
                ],
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

/// The line of running text, and of a heading that is [latin] in French:
/// Arabic letters stand taller, as on the web.
double readLine(BuildContext context) => isArabic(context) ? 1.6 : 1.45;
double headLine(BuildContext context, double latin) =>
    isArabic(context) ? 1.45 : latin;

/// The line of small words (13) that share their line with the larger text
/// around them, as under a figure.
double smallLine(BuildContext context) => isArabic(context) ? 1.846 : 1.67;

/// The little more a row takes on a phone in Arabic, [more] pixels of it.
double arabicAir(BuildContext context, double more) =>
    isArabic(context) && isPhoneWidth(context) ? more : 0;

/// The same on big screens, and [upright] pixels on an upright tablet.
double arabicWide(BuildContext context, double big, [double upright = 0]) =>
    !isArabic(context) || isPhoneWidth(context)
    ? 0
    : MediaQuery.sizeOf(context).width >= 1000
    ? big
    : upright;

/// The interface is in Arabic.
bool isArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

/// Wraps text typed by people (names, subjects, notes) in a Unicode
/// first-strong isolate: French inside the Arabic interface keeps its own
/// direction, so punctuation stays where it was typed ("FR et AR." and not
/// ".FR et AR"), and Arabic inside the French interface too.
String isolate(String s) => s.isEmpty ? s : '\u2068$s\u2069';

/// Facts joined by « · », each in its own direction: an Arabic category
/// beside a French department name, or a Latin name beside « 24 د », keeps
/// its order in both interfaces.
String facts(Iterable<String?> parts) {
  final list = [...parts.whereType<String>().where((s) => s.isNotEmpty)];
  final mixed = list.any(_arabic.hasMatch) && list.any(_latin.hasMatch);
  return (mixed ? list.map(isolate) : list).join(' · ');
}

final _latin = RegExp('[A-Za-z\u00C0-\u024F]');

final _arabic = RegExp(
  r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]',
);

/// A single-line name in its own script direction but on the interface's
/// reading side, so a Latin name in the Arabic interface is cut at its end
/// ("Ahmed Salem Ould…") and not at its start.
/// Tracks a title as the web does, [em] of its size, and a touch closer as it
/// grows: a browser draws each size in its own cut of Inter, the app has only
/// a few. From 22 up the cut for titles takes over. Phones keep the tracking
/// their theme gives, Arabic its own.
TextStyle? titleTracking(BuildContext context, TextStyle? s, double em) {
  if (s == null || isPhoneWidth(context) || isArabic(context)) return s;
  final px = MediaQuery.textScalerOf(context).scale(s.fontSize ?? 16);
  return px >= 22
      ? s.copyWith(fontFamily: Fonts.title, letterSpacing: px * em)
      : s.copyWith(letterSpacing: px * em - math.max(0, px - 14) * .035);
}

/// What the lines of a row, given as size and height, measure beyond whole
/// pixels: Flutter rounds each one, a browser does not, and a long list would
/// end a few pixels off. Goes into the row's padding.
double lineDrift(BuildContext context, List<(double, double)> lines) {
  final scaler = MediaQuery.textScalerOf(context);
  var drift = 0.0;
  for (final (size, height) in lines) {
    final line = scaler.scale(size) * height;
    drift += line - line.roundToDouble();
  }
  return drift;
}

/// Gives a text of any number of lines the height it has in a browser, which
/// does not round its lines to whole pixels as Flutter does.
class TrueLines extends SingleChildRenderObjectWidget {
  const TrueLines({
    super.key,
    required this.size,
    required this.height,
    required Widget super.child,
  });

  /// The font size and the line height of the text.
  final double size;
  final double height;

  double _drift(BuildContext context) => lineDrift(context, [(size, height)]);
  double _line(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(size) * height).roundToDouble();

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _TrueLinesBox(_line(context), _drift(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _TrueLinesBox)
        ..line = _line(context)
        ..drift = _drift(context)
        ..markNeedsLayout();
}

class _TrueLinesBox extends RenderProxyBox {
  _TrueLinesBox(this.line, this.drift);
  double line;
  double drift;

  /// Any height, but the whole width: an Arabic line starts on the right.
  static BoxConstraints _line(BoxConstraints c) => c.copyWith(minHeight: 0);

  double _true(double h) => math.max(0, h + (h / line).round() * drift);

  @override
  void performLayout() {
    child!.layout(_line(constraints), parentUsesSize: true);
    size = constraints.constrain(
      Size(child!.size.width, _true(child!.size.height)),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final s = child!.getDryLayout(_line(constraints));
    return constraints.constrain(Size(s.width, _true(s.height)));
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _true(child!.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _true(child!.getMaxIntrinsicHeight(width));
}

/// Moves its letters by a pixel or so without touching the layout: the app
/// seats a line on whole pixels, a browser between them. One value for
/// phones, one for upright tablets, one for big screens.
class Seat extends StatelessWidget {
  const Seat({
    super.key,
    this.phone = 0,
    this.upright = 0,
    this.big = 0,
    required this.child,
  });
  final double phone;
  final double upright;
  final double big;
  final Widget child;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: Offset(
      0,
      isPhoneWidth(context)
          ? phone
          : isRoomyScreen(context)
          ? big
          : upright,
    ),
    child: child,
  );
}

/// Tracks the title of a page: looser than a figure of the same size.
TextStyle? pageTitle(BuildContext context, TextStyle? s) {
  if (s == null || isPhoneWidth(context) || isArabic(context)) return s;
  final px = MediaQuery.textScalerOf(context).scale(s.fontSize ?? 28);
  // Below 30 the web's cut of the letters is a little wider.
  return s.copyWith(letterSpacing: (px < 30 ? -.006 : -.013) * px);
}

class NameText extends StatelessWidget {
  const NameText(
    this.name, {
    super.key,
    this.style,
    this.maxLines = 1,
    this.center = false,
  });

  final String name;
  final TextStyle? style;

  /// Centred (a tile), whatever the name's direction.
  final bool center;

  /// Null lets the text run on (a full card), still in its own direction.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final rtlUi = Directionality.of(context) == TextDirection.rtl;
    return Text(
      name,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textDirection: _arabic.hasMatch(name)
          ? TextDirection.rtl
          : TextDirection.ltr,
      textAlign: center
          ? TextAlign.center
          : (rtlUi ? TextAlign.right : TextAlign.left),
      style: style?.fontWeight == Weights.name
          ? titleTracking(context, style, -.02)
          : style,
    );
  }
}

/// Swipe towards the reading end to do the card's main action (admit,
/// acknowledge...). The card springs back and the list updates by itself.
class SwipeAction extends StatelessWidget {
  const SwipeAction({
    required super.key,
    required this.label,
    required this.icon,
    required this.onSwipe,
    required this.child,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final Future<void> Function() onSwipe;
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Dismissible(
      key: key!,
      direction: DismissDirection.startToEnd,
      dismissThresholds: const {DismissDirection.startToEnd: .35},
      confirmDismiss: (_) async {
        HapticFeedback.mediumImpact();
        await onSwipe();
        return false;
      },
      background: Container(
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsetsDirectional.only(start: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          gradient: LinearGradient(colors: [Palette.ink, Palette.ink]),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Palette.onInk),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Palette.onInk,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Placeholder shapes with a soft light sweeping across, shown while the
/// first data arrives, instead of an empty page that then jumps.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) => ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (r) {
        final x = -1.5 + 3 * _c.value;
        return LinearGradient(
          begin: Alignment(x - .6, -.3),
          end: Alignment(x + .6, .3),
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Palette.text.withValues(alpha: 0.08),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(r);
      },
      child: child,
    ),
  );
}

/// One rounded placeholder block.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Palette.surface,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// A column of card-shaped placeholders, for lists still loading.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4, this.height = 96});
  final int count;
  final double height;

  @override
  Widget build(BuildContext context) => Shimmer(
    child: Column(
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s + 2),
            child: Container(
              height: height,
              padding: const EdgeInsets.all(Space.m),
              decoration: BoxDecoration(
                color: Palette.surfaceLow,
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: Palette.stroke),
              ),
              child: Row(
                children: [
                  const SkeletonBox(width: 48, height: 48, radius: 24),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(
                          widthFactor: .7 - (i % 3) * .12,
                          child: const SkeletonBox(height: 16),
                        ),
                        const SizedBox(height: 12),
                        FractionallySizedBox(
                          widthFactor: .45,
                          child: const SkeletonBox(height: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// A sideways row (filter chips) that fades out at the edge where more
/// content waits, so nothing looks cut off.
class FadingRow extends StatefulWidget {
  const FadingRow({super.key, required this.children, this.edge});

  /// Runs to the edge of the screen, over this margin, and fades nowhere.
  final double? edge;
  final List<Widget> children;

  @override
  State<FadingRow> createState() => _FadingRowState();
}

class _FadingRowState extends State<FadingRow> {
  final _controller = ScrollController();
  bool _start = false;
  bool _end = false;
  Offset _down = Offset.zero;

  /// The chip just chosen slides to the middle, out of the faded edge. Only
  /// this row moves, never the page around it.
  void _centre(BuildContext chip) {
    final box = chip.findRenderObject();
    if (box == null || !_controller.hasClients) return;
    _controller.position.ensureVisible(
      box,
      alignment: .5,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Motion.out,
    );
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  void _update() {
    if (!mounted || !_controller.hasClients) return;
    final p = _controller.position;
    final start = p.pixels > 1;
    final end = p.pixels < p.maxScrollExtent - 1;
    if (start != _start || end != _end) {
      setState(() {
        _start = start;
        _end = end;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // In RTL the scroll start is on the right.
    final left = rtl ? _end : _start;
    final right = rtl ? _start : _end;
    final row = SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: widget.edge ?? 0),
      child: Row(
        children: [
          for (final c in widget.children)
            Builder(
              builder: (chip) => Listener(
                onPointerDown: (e) => _down = e.position,
                onPointerUp: (e) {
                  // A tap, not the end of a swipe.
                  if ((e.position - _down).distance < kTouchSlop) {
                    _centre(chip);
                  }
                },
                child: c,
              ),
            ),
        ],
      ),
    );
    final edge = widget.edge;
    if (edge != null) return Bleed(start: edge, end: edge, child: row);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        _update();
        return false;
      },
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => LinearGradient(
          colors: [
            left ? Colors.black.withValues(alpha: 0.0) : Colors.black,
            Colors.black,
            Colors.black,
            right ? Colors.black.withValues(alpha: 0.0) : Colors.black,
          ],
          stops: const [0, .06, .94, 1],
        ).createShader(rect),
        child: row,
      ),
    );
  }
}

/// « Tout voir → »: on hover the arrow slides on and an underline fades in
/// under the words; 48 px high for touch.
class LinkButton extends StatefulWidget {
  const LinkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  /// Red for what removes; blue without it.
  final Color? color;

  final String label;

  /// For an action rather than a page: shown before the words, no arrow.
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  State<LinkButton> createState() => _LinkButtonState();
}

class _LinkButtonState extends State<LinkButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const t = Duration(milliseconds: 180);
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: isPhoneWidth(context) ? 13 : 15,
      color: (widget.color ?? Palette.link),
    );
    return TextButton(
      onPressed: widget.onPressed,
      onHover: (v) => setState(() => _hover = v),
      style: TextButton.styleFrom(
        foregroundColor: (widget.color ?? Palette.link),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: Space.s),
        overlayColor: Colors.transparent,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 18),
            const Padding(padding: EdgeInsetsDirectional.only(end: 6)),
          ],
          Flexible(
            child: AnimatedDefaultTextStyle(
              duration: still ? Duration.zero : t,
              curve: Motion.out,
              style: style!.copyWith(
                decoration: TextDecoration.underline,
                decorationThickness: 1.5,
                decorationColor: (widget.color ?? Palette.link).withValues(
                  alpha: _hover ? 1 : 0,
                ),
              ),
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (widget.icon == null && widget.color == null) ...[
            const Padding(padding: EdgeInsetsDirectional.only(end: 6)),
            AnimatedSlide(
              duration: still ? Duration.zero : t,
              curve: Motion.out,
              offset: Offset(_hover ? (rtl ? -.2 : .2) : 0, 0),
              child: Icon(
                rtl ? AppIcons.caretLeft : AppIcons.caretRight,
                size: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The small capsule buttons of a row in a box: ink for the main action,
/// soft grey for the other. 36 px to the eye, 48 to the finger.
class CapsuleButton extends StatelessWidget {
  const CapsuleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.kind = PillKind.soft,
    this.tall = false,
  });

  /// The same action as [b], in the row's shape.
  factory CapsuleButton.of(PillButton b) => CapsuleButton(
    tall: true,
    label: b.label,
    onPressed: b.busy ? null : b.onPressed,
    busy: b.busy,
    icon: b.kind == PillKind.gold ? b.icon : null,
    kind: b.kind,
  );

  final String label;
  final VoidCallback? onPressed;

  /// At work: its colours stay, a small wheel in place of its icon.
  final bool busy;
  final Widget? icon;
  final PillKind kind;

  /// Under a message: 38 px, letters of 14.
  final bool tall;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: switch (kind) {
        PillKind.gold => Palette.ink,
        PillKind.soft => Palette.innerHigh,
        _ => Palette.tintSoft,
      },
      foregroundColor: switch (kind) {
        PillKind.gold => Palette.onInk,
        PillKind.soft => Palette.text,
        _ => Palette.link,
      },
      disabledBackgroundColor: busy && kind == PillKind.gold
          ? Palette.ink
          : Palette.innerHigh,
      disabledForegroundColor: busy && kind == PillKind.gold
          ? Palette.onInk
          : Palette.muted,
      animationDuration: Duration.zero,
      elevation: 0,
      minimumSize: Size(0, tall ? 38 : 36),
      padding: EdgeInsets.symmetric(horizontal: tall ? 18 : Space.m),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.button),
      ),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontSize: isPhoneWidth(context) && !tall ? 13 : 14,
        fontWeight: FontWeight.w600,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (busy) ...[
          ButtonWheel(
            color: kind == PillKind.gold ? Palette.onInk : Palette.link,
          ),
          const SizedBox(width: Space.s),
        ] else if (icon != null) ...[
          icon!,
          const SizedBox(width: Space.s),
        ],
        Flexible(child: Text(label)),
      ],
    ),
  );
}

/// The tools of a list page (search, filters, its button). On a phone they
/// are the first thing in the list and leave with it as it scrolls;
/// elsewhere the header holds them.
class PageTools extends StatelessWidget {
  const PageTools(this.tools, {super.key});
  final List<Widget> tools;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: isPhoneWidth(context) ? 14 : 20),
    child: Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: tools,
    ),
  );
}

/// A quiet sentence under a list: a small icon, then the words.
class PageHint extends StatelessWidget {
  const PageHint(this.words, {super.key, required this.icon});
  final String words;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Space.m),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 9,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: Palette.muted),
        ),
        Expanded(
          child: Text(
            words,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Palette.muted),
          ),
        ),
      ],
    ),
  );
}

/// Filter chips on as many lines as they need.
class ChipLines extends StatelessWidget {
  const ChipLines({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.s,
    runSpacing: chipLines(context),
    children: children,
  );
}

/// One choice among a few, in a capsule: white, blue once chosen. Its icon
/// and words stand as far from the edges as each other.
class Choice extends StatelessWidget {
  const Choice({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    this.error = false,
    this.backgroundColor,
    this.slim = false,
    this.section = false,
  });

  /// A section of the page: a bigger icon, blue until it is chosen.
  final bool section;

  /// 34 high with wider sides, for the few choices of a page's top.
  final bool slim;
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final IconData? icon;

  /// Nothing was chosen where something must be.
  final bool error;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Palette.onInk : Palette.text;
    // The room around the words belongs to the label: a chip measures it
    // without its own padding and would cut the second line of a long name.
    // By night the hairline of the chip takes a pixel of it on each side.
    final rim = Scheme.current.isDark && !selected && !error ? 1.0 : 0.0;
    final room = EdgeInsets.symmetric(
      horizontal:
          -rim +
          (slim
              ? 21
              : isPhoneWidth(context)
              ? 17
              : isRoomyScreen(context)
              ? 16.5
              : 16.85),
      vertical:
          -rim +
          (slim
              ? (isRoomyScreen(context) ? 8 : 9.6)
              : icon == null
              ? 5
              : section || isRoomyScreen(context)
              ? 11
              : isPhoneWidth(context)
              ? 12.5
              : 12),
    );
    return ChoiceChip(
      padding: EdgeInsets.zero,
      labelPadding: EdgeInsets.zero,
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
        fontSize: 14,
        fontWeight: section ? FontWeight.w500 : null,
        height: 1.15,
        letterSpacing: Localizations.localeOf(context).languageCode == 'ar'
            ? 0
            : -.2,
        color: fg,
      ),
      label: Padding(
        padding: room,
        child: icon == null
            // A long name takes a second line, as on the web.
            ? ConstrainedBox(
                constraints: BoxConstraints(minHeight: slim ? 0 : 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      softWrap: true,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: section ? 18 : 15,
                    color: section && !selected ? Palette.link : fg,
                  ),
                  const Padding(padding: EdgeInsets.only(left: 7)),
                  Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                ],
              ),
      ),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      backgroundColor: backgroundColor,
      side: error ? BorderSide(color: Palette.alert, width: 1.5) : null,
    );
  }
}

/// The space between lines of chips. Their 48 px touch area already sets
/// them apart; Arabic letters fill more of it.
double chipLines(BuildContext context) => 0;

/// The answers under a detail: one under the other on a phone, side by side
/// where there is room.
class StackedButtons extends StatelessWidget {
  const StackedButtons(this.buttons, {super.key, this.slim = false})
    : split = false,
      firstAlone = false;

  /// On a phone too they share lines, as wide as their words ask; with
  /// [firstAlone] the first keeps a line to itself.
  const StackedButtons.split(this.buttons, {super.key, this.firstAlone = false})
    : split = true,
      slim = false;

  final List<PillButton> buttons;
  final bool split;

  /// 48 high and 8 apart: the foot of a window.
  final bool slim;
  final bool firstAlone;

  double get _gap => slim ? 8 : 10;

  @override
  Widget build(BuildContext context) => QuietButtons(
    child: split && buttons.length > 1
        ? LayoutBuilder(
            builder: (context, box) => _lines(context, box.maxWidth),
          )
        : _column([
            for (final b in buttons) [_tall(b)],
          ]),
  );

  Widget _tall(PillButton b) => PillButton(
    label: b.label,
    onPressed: b.onPressed,
    busy: b.busy,
    kind: b.kind,
    icon: b.icon,
    height: slim ? 48 : 50,
    expand: true,
  );

  /// What a button asks for: its words, its icon and the room at its sides.
  double _wanted(BuildContext context, PillButton b) {
    final words = TextPainter(
      text: TextSpan(
        text: b.label,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = words.width;
    words.dispose();
    return width + 42 + (b.icon == null ? 0 : 26);
  }

  Widget _lines(BuildContext context, double room) {
    final lines = <List<Widget>>[];
    var line = <(PillButton, double)>[];
    var used = 0.0;
    void end() {
      if (line.isEmpty) return;
      final spare = (room - used) / line.length;
      lines.add([
        for (final (b, w) in line)
          Expanded(
            flex: ((w + spare) * 10).round().clamp(1, 100000),
            child: _tall(b),
          ),
      ]);
      line = [];
      used = 0;
    }

    for (final (i, b) in buttons.indexed) {
      final w = _wanted(context, b);
      if (line.isNotEmpty && used + _gap + w > room) end();
      used += (line.isEmpty ? 0 : _gap) + w;
      line.add((b, w));
      if (i == 0 && firstAlone) end();
    }
    end();
    return _column(lines);
  }

  Widget _column(List<List<Widget>> lines) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, line) in lines.indexed) ...[
        if (i > 0) Padding(padding: EdgeInsets.only(top: _gap)),
        if (line.length == 1 && line.first is! Expanded)
          line.first
        else
          Row(
            children: [
              for (final (j, b) in line.indexed) ...[
                if (j > 0)
                  Padding(padding: EdgeInsetsDirectional.only(end: _gap)),
                b,
              ],
            ],
          ),
      ],
    ],
  );
}
