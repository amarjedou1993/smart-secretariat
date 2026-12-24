import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show modulesOffProvider;
import '../../app/office_board.dart';
import '../../app/protocol.dart';
import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../app/speeches.dart' show entrustedPagesProvider;
import '../../core/greeting.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/availability.dart';
import '../reception/reception_ui.dart' show RoundIconButton;
import '../spoken/button.dart' show SpokenRound, speak, spokenButtonProvider;
import '../spoken/mark.dart' show SpeakIcon;
import 'office_boxes.dart';

/// True where the home is the big screen of the office: chosen on this
/// device, and large enough for it.
bool boardShown(BuildContext context, WidgetRef ref) =>
    ref.watch(officeBoardOnProvider) && isBigScreen(MediaQuery.sizeOf(context));

/// On the usual home of a big tablet or a computer: opens the big screen.
class BigScreenButton extends ConsumerWidget {
  const BigScreenButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isBigScreen(MediaQuery.sizeOf(context))) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    return LinkButton(
      label: l.bigScreen,
      icon: AppIcons.squaresFour,
      onPressed: () {
        HapticFeedback.selectionClick();
        ref.read(officeBoardOnProvider.notifier).set(true);
      },
    );
  }
}

/// The big screen of the Minister's or the SG's office: boxes one moves,
/// resizes, hides and brings back, as the widgets of an iPad.
class OfficeBoardScreen extends ConsumerStatefulWidget {
  const OfficeBoardScreen({super.key});

  @override
  ConsumerState<OfficeBoardScreen> createState() => _OfficeBoardScreenState();
}

/// What the finger holds.
class _Hold {
  _Hold(this.box, this.from, this.rect, this.cell, {required this.resizing});
  final OfficeBox box;

  /// The arrangement when the finger came down.
  final List<BoxSpot> from;

  /// Where the box is now, under the finger.
  Rect rect;

  /// The size of a cell, kept while the finger is down.
  final Size cell;
  final bool resizing;
}

class _OfficeBoardScreenState extends ConsumerState<OfficeBoardScreen>
    with SingleTickerProviderStateMixin {
  static const _gap = Space.m;

  /// Room round each box for the buttons on its corners: outside its own
  /// area nothing can be touched.
  static const rim = 10.0;

  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  final _scroll = ScrollController();
  final _back = <List<BoxSpot>>[];
  bool _editing = false;
  _Hold? _hold;

  /// The arrangement shown while a finger moves a box, not yet kept.
  List<BoxSpot>? _draft;

  /// Fading away, before it leaves the arrangement.
  OfficeBox? _leaving;
  Timer? _edge;

  int _columns = BoardGrid.wide;

  @override
  void dispose() {
    _edge?.cancel();
    _shake.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  OfficeBoard get _board => ref.read(officeBoardProvider(_columns).notifier);
  List<BoxSpot> get _kept => ref.read(officeBoardProvider(_columns));

  void _edit(bool on) {
    HapticFeedback.mediumImpact();
    setState(() {
      _editing = on;
      _back.clear();
    });
    if (on && !_still) {
      _shake.repeat(reverse: true);
    } else {
      _shake.stop();
    }
  }

  /// Keeps a new arrangement; the former one stays one tap away.
  void _keep(List<BoxSpot> shown) {
    final all = _kept;
    // Boxes of a module switched off keep their place for later.
    final hidden = [
      for (final s in all)
        if (!boxAvailable(ref, s.box)) s,
    ];
    final next = [...shown, ...hidden];
    if (_same(next, all)) return;
    setState(() => _back.add(all));
    _board.set(next);
  }

  static bool _same(List<BoxSpot> a, List<BoxSpot> b) =>
      a.length == b.length && a.toSet().containsAll(b);

  void _undo() {
    if (_back.isEmpty) return;
    HapticFeedback.selectionClick();
    final last = _back.removeLast();
    _board.set(last);
    setState(() {});
  }

  Future<void> _remove(OfficeBox box) async {
    if (_leaving != null) return;
    HapticFeedback.mediumImpact();
    setState(() => _leaving = box);
    if (!_still) await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    setState(() => _leaving = null);
    _keep(BoardGrid.remove(_shown(), box));
  }

  List<BoxSpot> _shown() => BoardGrid.settle([
    for (final s in _kept)
      if (boxAvailable(ref, s.box)) s,
  ]);

  Future<void> _add() async {
    final l = AppLocalizations.of(context);
    final box = await showAppDialog<OfficeBox>(
      context: context,
      builder: (_) => _Gallery(
        title: l.boardAddTitle,
        boxes: [
          for (final b in OfficeBox.values)
            if (boxAvailable(ref, b)) b,
        ],
        shown: {for (final s in _shown()) s.box},
      ),
    );
    if (box == null || !mounted) return;
    _keep(BoardGrid.add(_shown(), box, _columns));
    if (!_editing) _edit(true);
    // Bring it into view when it went under the others.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final s = _shown().where((s) => s.box == box).firstOrNull;
      if (s == null || s.y == 0) return;
      final to = _scroll.position.maxScrollExtent;
      if (to > 0 && s.bottom == BoardGrid.rows(_shown())) {
        _still
            ? _scroll.jumpTo(to)
            : _scroll.animateTo(
                to,
                duration: const Duration(milliseconds: 320),
                curve: Motion.out,
              );
      }
    });
  }

  // ---- The finger ----

  void _grab(BoxSpot s, Rect rect, Size cell, {bool resizing = false}) {
    if (_hold != null || _leaving != null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      final from = _shown();
      _hold = _Hold(s.box, from, rect, cell, resizing: resizing);
      _draft = from;
    });
  }

  void _drag(Offset delta, double width) {
    final h = _hold;
    if (h == null) return;
    final step = Size(h.cell.width + _gap, h.cell.height + _gap);
    if (h.resizing) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final dx = rtl ? -delta.dx : delta.dx;
      final min = h.box.min;
      h.rect = Rect.fromLTWH(
        h.rect.left,
        h.rect.top,
        (h.rect.width + dx).clamp(
          min.$1 * step.width - _gap,
          math.max(min.$1 * step.width - _gap, width - h.rect.left),
        ),
        (h.rect.height + delta.dy).clamp(
          min.$2 * step.height - _gap,
          12 * step.height - _gap,
        ),
      );
      final next = BoardGrid.resize(
        h.from,
        h.box,
        ((h.rect.width + _gap) / step.width).round(),
        ((h.rect.height + _gap) / step.height).round(),
        _columns,
      );
      _show(next);
      return;
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    h.rect = h.rect.shift(Offset(rtl ? -delta.dx : delta.dx, delta.dy));
    _show(
      BoardGrid.move(
        h.from,
        h.box,
        (h.rect.left / step.width).round(),
        (h.rect.top / step.height).round(),
        _columns,
      ),
    );
    _nearEdge(width);
  }

  void _show(List<BoxSpot> next) {
    if (!_same(next, _draft ?? const [])) HapticFeedback.selectionClick();
    setState(() => _draft = next);
  }

  /// A box held against the top or the bottom rolls the screen that way.
  void _nearEdge(double width) {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    double pull() {
      final h = _hold;
      if (h == null || h.resizing) return 0;
      final top = h.rect.top - p.pixels;
      final bottom = h.rect.bottom - p.pixels - p.viewportDimension;
      if (top < -h.cell.height * .4 && p.pixels > 0) return -8;
      if (bottom > h.cell.height * .4 && p.pixels < p.maxScrollExtent) return 8;
      return 0;
    }

    if (pull() == 0 || _edge != null) return;
    _edge = Timer.periodic(const Duration(milliseconds: 16), (t) {
      final by = mounted ? pull() : 0.0;
      if (by == 0) {
        t.cancel();
        _edge = null;
        return;
      }
      final before = p.pixels;
      p.jumpTo((before + by).clamp(0, p.maxScrollExtent));
      _drag(Offset(0, p.pixels - before), width);
    });
  }

  void _drop() {
    final h = _hold;
    if (h == null) return;
    _edge?.cancel();
    _edge = null;
    HapticFeedback.lightImpact();
    final next = _draft!;
    setState(() {
      _hold = null;
      _draft = null;
    });
    _keep(next);
  }

  // ---- Screen ----

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    _columns = size.width >= size.height ? BoardGrid.wide : BoardGrid.tall;
    ref.watch(officeBoardProvider(_columns));
    ref.watch(modulesOffProvider);
    final spots = _draft ?? _shown();
    return BackButtonListener(
      onBackButtonPressed: () async {
        final root = Navigator.of(context, rootNavigator: true);
        if (root.canPop() || !_editing) return false;
        _edit(false);
        return true;
      },
      child: CallbackShortcuts(
        bindings: {
          if (_editing)
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                _edit(false),
        },
        child: Scaffold(
          backgroundColor: Palette.page,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.l - rim,
                Space.l,
                Space.l - rim,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: rim),
                    height: 80 * _letters(context),
                    child: AnimatedSwitcher(
                      duration: _still
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      child: _editing
                          ? _EditBar(
                              key: const ValueKey('edit'),
                              onUndo: _back.isEmpty ? null : _undo,
                              onAdd: _add,
                              onReset: () {
                                HapticFeedback.mediumImpact();
                                _keep([
                                  for (final s in _board.start)
                                    if (boxAvailable(ref, s.box)) s,
                                ]);
                              },
                              onDone: () => _edit(false),
                            )
                          : _Greeting(
                              key: const ValueKey('greeting'),
                              onEdit: () => _edit(true),
                            ),
                    ),
                  ),
                  const Padding(padding: EdgeInsets.only(top: 6)),
                  Expanded(
                    child: spots.isEmpty
                        ? _Empty(text: l.boardEmpty, onAdd: _add)
                        : LayoutBuilder(
                            builder: (context, box) => _grid(box, spots),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Larger system letters need taller rows.
  static double _letters(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1.0, 1.6);

  Widget _grid(BoxConstraints box, List<BoxSpot> spots) {
    final width = box.maxWidth - 2 * rim;
    final cellW = (width - _gap * (_columns - 1)) / _columns;
    // The boxes fill the screen; past a point they keep a readable height
    // and the screen scrolls instead.
    final used = BoardGrid.rows(spots);
    final fit = math.max(used, _columns == BoardGrid.wide ? 4 : 6);
    final room = box.maxHeight - rim - Space.l;
    final cellH =
        _hold?.cell.height ??
        math.max((room - _gap * (fit - 1)) / fit, 84 * _letters(context));
    final cell = Size(cellW, cellH);
    double left(int x) => x * (cellW + _gap);
    double top(int y) => y * (cellH + _gap);
    Rect rectOf(BoxSpot s) => Rect.fromLTWH(
      left(s.x),
      top(s.y),
      s.w * cellW + (s.w - 1) * _gap,
      s.h * cellH + (s.h - 1) * _gap,
    );
    final hold = _hold;
    final height =
        math.max(top(used) - _gap, hold == null ? 0.0 : hold.rect.bottom) +
        Space.l;
    final held = spots.where((s) => s.box == hold?.box).firstOrNull;
    // The box in hand is painted last, over the others; the order must not
    // depend on anything else, or the boxes would lose their state.
    final order = [...spots]
      ..sort((a, b) => a.box.index.compareTo(b.box.index));
    if (held != null) {
      order
        ..remove(held)
        ..add(held);
    }
    final move = _still ? Duration.zero : const Duration(milliseconds: 380);
    return ClipRect(
      clipper: _BelowBar(_scroll),
      child: SingleChildScrollView(
        controller: _scroll,
        clipBehavior: Clip.none,
        child: SizedBox(
          height: math.max(height + rim, box.maxHeight),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Where the box will land.
              if (held != null)
                _Placed(
                  key: const ValueKey('landing'),
                  rect: rectOf(held).shift(const Offset(rim, rim)),
                  duration: move,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Palette.fill,
                      borderRadius: BorderRadius.circular(Radii.box),
                    ),
                  ),
                ),
              for (final s in order)
                _Placed(
                  key: ValueKey(s.box),
                  rect: (s.box == hold?.box ? hold!.rect : rectOf(s))
                      .shift(const Offset(rim, rim))
                      .inflate(rim),
                  duration: s.box == hold?.box ? Duration.zero : move,
                  child: _BoardBox(
                    spot: s,
                    columns: _columns,
                    editing: _editing,
                    held: s.box == hold?.box,
                    resizing: s.box == hold?.box && hold!.resizing,
                    leaving: s.box == _leaving,
                    shake: _shake,
                    onHold: () => _edit(true),
                    onGrab: ({required resizing}) =>
                        _grab(s, rectOf(s), cell, resizing: resizing),
                    onDrag: (d) => _drag(d, width),
                    onDrop: _drop,
                    onRemove: () => _remove(s.box),
                    onResize: (w, h) => _keep(
                      BoardGrid.resize(_shown(), s.box, w, h, _columns),
                    ),
                    onStep: (dx, dy) => _keep(
                      BoardGrid.step(_shown(), s.box, dx, dy, _columns),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Boxes that scroll up go under the top bar, not over it. The sides and the
/// bottom stay open for shadows, and so does the top until the board scrolls.
class _BelowBar extends CustomClipper<Rect> {
  _BelowBar(this.scroll) : super(reclip: scroll);
  final ScrollController scroll;

  @override
  Rect getClip(Size size) {
    final scrolled = scroll.hasClients && scroll.offset > 0;
    return Rect.fromLTRB(
      -size.width,
      scrolled ? 0 : -size.height,
      size.width * 2,
      size.height * 2,
    );
  }

  @override
  bool shouldReclip(_BelowBar old) => old.scroll != scroll;
}

/// A box at its place, gliding there when the place changes. [rect] counts
/// from the reading side.
class _Placed extends StatelessWidget {
  const _Placed({
    super.key,
    required this.rect,
    required this.duration,
    required this.child,
  });
  final Rect rect;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedPositionedDirectional(
    duration: duration,
    curve: Motion.sheet,
    start: rect.left,
    top: rect.top,
    width: rect.width,
    height: rect.height,
    child: child,
  );
}

/// One box: its content, and in edit mode what moves, resizes or hides it.
class _BoardBox extends StatelessWidget {
  const _BoardBox({
    required this.spot,
    required this.columns,
    required this.editing,
    required this.held,
    required this.resizing,
    required this.leaving,
    required this.shake,
    required this.onHold,
    required this.onGrab,
    required this.onDrag,
    required this.onDrop,
    required this.onRemove,
    required this.onResize,
    required this.onStep,
  });
  final BoxSpot spot;
  final int columns;
  final bool editing;
  final bool held;
  final bool resizing;
  final bool leaving;
  final Animation<double> shake;
  final VoidCallback onHold;
  final void Function({required bool resizing}) onGrab;
  final ValueChanged<Offset> onDrag;
  final VoidCallback onDrop;
  final VoidCallback onRemove;
  final void Function(int w, int h) onResize;
  final void Function(int dx, int dy) onStep;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = boxName(l, spot.box);
    final still = MediaQuery.disableAnimationsOf(context);
    final lifted = held && !resizing;
    final time = still ? Duration.zero : const Duration(milliseconds: 200);
    final face = AnimatedContainer(
      duration: time,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        color: Palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.box),
          side: Scheme.current.isDark
              ? BorderSide(color: Palette.boxEdge)
              : BorderSide.none,
        ),
        shadows: lifted ? Elevation.lifted : const [],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: IgnorePointer(
          ignoring: editing,
          child: BoxLevel(
            level: 1,
            child: BoardEditing(
              on: editing,
              child: OfficeBoxContent(box: spot.box),
            ),
          ),
        ),
      ),
    );
    final box = Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          container: true,
          label: name,
          child: Padding(
            padding: const EdgeInsets.all(_OfficeBoardScreenState.rim),
            child: editing
                ? _Handle(
                    onGrab: () => onGrab(resizing: false),
                    onDrag: onDrag,
                    onDrop: onDrop,
                    cursor: held
                        ? SystemMouseCursors.grabbing
                        : SystemMouseCursors.grab,
                    child: ExcludeFocus(child: face),
                  )
                : GestureDetector(onLongPress: onHold, child: face),
          ),
        ),
        if (editing) ...[
          PositionedDirectional(
            top: 2,
            start: 2,
            child: _Shown(
              visible: !held,
              child: _RoundTool(
                icon: AppIcons.minus,
                label: l.boardHideNamed(name),
                onTap: onRemove,
              ),
            ),
          ),
          PositionedDirectional(
            top: 2,
            end: 2,
            child: _Shown(
              visible: !held,
              child: AppMenu(
                items: _menu(l),
                builder: (context, toggle) => _RoundTool(
                  icon: AppIcons.dotsThree,
                  label: l.boardMenu(name),
                  onTap: toggle,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: 0,
            end: 0,
            child: _Shown(
              visible: !lifted,
              child: Semantics(
                label: l.boardResize(name),
                child: _Handle(
                  onGrab: () => onGrab(resizing: true),
                  onDrag: onDrag,
                  onDrop: onDrop,
                  cursor: Directionality.of(context) == TextDirection.rtl
                      ? SystemMouseCursors.resizeUpRightDownLeft
                      : SystemMouseCursors.resizeUpLeftDownRight,
                  child: SizedBox.square(
                    dimension: 56,
                    child: CustomPaint(
                      painter: _CornerPainter(
                        color: resizing ? Palette.gold : Palette.muted,
                        ground: Palette.page,
                        rtl: Directionality.of(context) == TextDirection.rtl,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
    return _Arrive(
      child: AnimatedOpacity(
        duration: time,
        opacity: leaving ? 0 : 1,
        child: AnimatedScale(
          duration: time,
          curve: Motion.out,
          scale: leaving
              ? .8
              : lifted
              ? 1.03
              : 1,
          // The same widgets whether the box is held or not: rebuilt from
          // scratch, it would lose the finger that holds it.
          child: AnimatedBuilder(
            animation: shake,
            // Apple's wiggle, less than a pixel or two at the edge however
            // wide the box; neighbours lean opposite ways.
            builder: (context, child) => Transform.rotate(
              angle: editing && !held && !still
                  ? (spot.box.index.isEven ? 1 : -1) *
                        (shake.value - .5) *
                        .022 /
                        math.max(spot.w, spot.h)
                  : 0,
              child: child,
            ),
            child: RepaintBoundary(child: box),
          ),
        ),
      ),
    );
  }

  /// Everything the finger can do, one line each.
  List<AppMenuItem> _menu(AppLocalizations l) {
    final b = spot.box;
    bool on((int, int) s) =>
        spot.w == math.min(s.$1, columns) && spot.h == s.$2;
    return [
      for (final (label, s) in [
        (l.boardSmall, b.small),
        (l.boardMedium, b.medium),
        (l.boardLarge, b.large),
      ])
        AppMenuItem(
          label: label,
          checked: on(s),
          onTap: () => onResize(s.$1, s.$2),
        ),
      AppMenuItem(
        label: l.boardLeft,
        icon: AppIcons.arrowLeft,
        gapAbove: true,
        onTap: () => onStep(l.localeName == 'ar' ? 1 : -1, 0),
      ),
      AppMenuItem(
        label: l.boardRight,
        icon: AppIcons.arrowRight,
        onTap: () => onStep(l.localeName == 'ar' ? -1 : 1, 0),
      ),
      AppMenuItem(
        label: l.boardUp,
        icon: AppIcons.arrowUp,
        onTap: () => onStep(0, -1),
      ),
      AppMenuItem(
        label: l.boardDown,
        icon: AppIcons.arrowDown,
        onTap: () => onStep(0, 1),
      ),
      AppMenuItem(
        label: l.boardHide,
        icon: AppIcons.minus,
        destructive: true,
        gapAbove: true,
        onTap: onRemove,
      ),
    ];
  }
}

/// Follows the finger from the first touch, before the page can scroll.
class _Handle extends StatelessWidget {
  const _Handle({
    required this.onGrab,
    required this.onDrag,
    required this.onDrop,
    required this.cursor,
    required this.child,
  });
  final VoidCallback onGrab;
  final ValueChanged<Offset> onDrag;
  final VoidCallback onDrop;
  final MouseCursor cursor;
  final Widget child;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: cursor,
    child: RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        _EagerPan: GestureRecognizerFactoryWithHandlers<_EagerPan>(
          _EagerPan.new,
          (r) => r
            ..onStart = ((_) => onGrab())
            // Already in the board's own measure, however enlarged.
            ..onUpdate = ((d) => onDrag(d.delta))
            ..onEnd = ((_) => onDrop())
            ..onCancel = onDrop,
        ),
      },
      child: child,
    ),
  );
}

class _EagerPan extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

/// Fades a tool away while the box is in hand; it keeps its place, so the
/// finger that holds it is never lost.
class _Shown extends StatelessWidget {
  const _Shown({required this.visible, required this.child});
  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !visible,
    child: AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: visible ? 1 : 0,
      child: child,
    ),
  );
}

/// The small round buttons on a box's corners: 32 to the eye, 48 to the
/// finger.
class _RoundTool extends StatelessWidget {
  const _RoundTool({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    padding: EdgeInsets.zero,
    onPressed: onTap,
    icon: Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Palette.surfaceHigh,
        border: Border.all(color: Palette.page, width: 2),
      ),
      child: Icon(icon, size: 16, color: Palette.text),
    ),
  );
}

/// The thick curved line on the corner one pulls, as on iPadOS.
class _CornerPainter extends CustomPainter {
  const _CornerPainter({
    required this.color,
    required this.ground,
    required this.rtl,
  });
  final Color color;
  final Color ground;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    // The box's own corner is 10 inside this square.
    final edge = size.width - 10 - 3;
    const r = Radii.box - 3;
    final path = Path()
      ..moveTo(edge, edge - r - 2)
      ..lineTo(edge, edge - r)
      ..arcToPoint(Offset(edge - r, edge), radius: const Radius.circular(r))
      ..lineTo(edge - r - 2, edge);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawPath(
        path,
        pen
          ..color = ground
          ..strokeWidth = 10,
      )
      ..drawPath(
        path,
        pen
          ..color = color
          ..strokeWidth = 6,
      );
  }

  @override
  bool shouldRepaint(_CornerPainter old) =>
      old.color != color || old.ground != ground || old.rtl != rtl;
}

/// A box just added grows into place.
class _Arrive extends StatelessWidget {
  const _Arrive({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 320),
    curve: Motion.out,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.scale(scale: .94 + .06 * t, child: child),
    ),
    child: child,
  );
}

// ---- The line at the top ------------------------------------------------------

class _Greeting extends ConsumerWidget {
  const _Greeting({super.key, required this.onEdit});
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(minuteProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final office = ref.watch(officeProvider);
    final role = ref.watch(currentUserProvider).value?.role;
    final address = office == Office.sg ? l.sgAddress : l.ministerAddress;
    final date = withHijri(
      latinDigits(DateFormat.MMMMEEEEd(locale).format(now)),
      ref.watch(hijriTodayProvider),
      ar: isArabic(context),
    );
    final pages = navFor(
      l,
      role,
      off: ref.watch(modulesOffProvider),
      simple: simpleNavOf(ref, role),
      entrusted: ref.watch(entrustedPagesProvider),
    );
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                toBeginningOfSentenceCase(date),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(
                  color: Palette.muted,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: Space.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  header: true,
                  child: Text(
                    '${greetingFor(l, now)}, $address',
                    maxLines: 1,
                    style: text.displaySmall?.copyWith(fontSize: 34),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: Space.l),
        const MinisterAvailability(large: true),
        const SizedBox(width: Space.sm),
        if (ref.watch(spokenButtonProvider)) ...[
          // A tablet held upright: the round button alone.
          if (MediaQuery.sizeOf(context).width <
              MediaQuery.textScalerOf(context).scale(1000))
            const SpokenRound()
          else
            PillButton(
              label: l.spokenOpen,
              height: 44,
              icon: const SpeakIcon(),
              onPressed: () => speak(context),
            ),
          const SizedBox(width: Space.sm),
        ],
        // Large letters on a tablet held upright: its icon says it.
        if (MediaQuery.sizeOf(context).width <
            MediaQuery.textScalerOf(context).scale(650))
          RoundIconButton(
            icon: AppIcons.squaresFour,
            tooltip: l.boardEdit,
            onPressed: onEdit,
          )
        else
          PillButton(
            label: l.boardEdit,
            kind: PillKind.soft,
            height: 44,
            icon: const Icon(AppIcons.squaresFour, size: 18),
            onPressed: onEdit,
          ),
        const SizedBox(width: Space.sm),
        AppMenu(
          items: [
            for (final p in pages)
              if (p.path != '/')
                AppMenuItem(
                  label: p.label,
                  icon: p.icon,
                  onTap: () => context.go(p.path),
                ),
            AppMenuItem(
              label: l.bigScreenLeave,
              hint: l.bigScreenLeaveHint,
              icon: AppIcons.deviceTablet,
              gapAbove: true,
              onTap: () => ref.read(officeBoardOnProvider.notifier).set(false),
            ),
          ],
          builder: (context, toggle) => RoundIconButton(
            icon: AppIcons.list,
            tooltip: l.boardPages,
            onPressed: toggle,
          ),
        ),
        const SizedBox(width: Space.xs),
        const HeaderTools(),
      ],
    );
  }
}

class _EditBar extends StatelessWidget {
  const _EditBar({
    super.key,
    required this.onUndo,
    required this.onAdd,
    required this.onReset,
    required this.onDone,
  });
  final VoidCallback? onUndo;
  final VoidCallback onAdd;
  final VoidCallback onReset;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l.boardEditTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.displaySmall?.copyWith(fontSize: 26),
                ),
              ),
              const SizedBox(height: Space.xs),
              Text(
                l.boardEditHint,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium?.copyWith(color: Palette.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: Space.m),
        Opacity(
          opacity: onUndo == null ? .4 : 1,
          child: RoundIconButton(
            icon: AppIcons.arrowCounterClockwise,
            tooltip: l.boardUndo,
            onPressed: onUndo,
          ),
        ),
        const SizedBox(width: Space.xs),
        AppMenu(
          items: [
            AppMenuItem(
              label: l.boardReset,
              icon: AppIcons.squaresFour,
              onTap: onReset,
            ),
          ],
          builder: (context, toggle) => RoundIconButton(
            icon: AppIcons.dotsThree,
            tooltip: l.boardMore,
            onPressed: toggle,
          ),
        ),
        const SizedBox(width: Space.sm),
        PillButton(
          label: l.boardAdd,
          kind: PillKind.soft,
          height: 48,
          icon: const Icon(AppIcons.plus, size: 18),
          onPressed: onAdd,
        ),
        const SizedBox(width: Space.sm),
        PillButton(label: l.boardDone, height: 48, onPressed: onDone),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text, required this.onAdd});
  final String text;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: Space.m),
        PillButton(
          label: AppLocalizations.of(context).boardAdd,
          icon: const Icon(AppIcons.plus, size: 18),
          onPressed: onAdd,
        ),
      ],
    ),
  );
}

// ---- Adding a box -------------------------------------------------------------

/// Every box one can have, with a word on each; those already on the
/// screen carry a tick.
class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.title,
    required this.boxes,
    required this.shown,
  });
  final String title;
  final List<OfficeBox> boxes;
  final Set<OfficeBox> shown;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final order = [
      for (final b in boxes)
        if (!shown.contains(b)) b,
      for (final b in boxes)
        if (shown.contains(b)) b,
    ];
    return SheetFrame(
      maxWidth: 640,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(title: title),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Space.l,
                Space.s,
                Space.l,
                Space.l,
              ),
              child: DetailBox(
                indent: 72,
                rows: [
                  for (final b in order)
                    _GalleryRow(
                      box: b,
                      name: boxName(l, b),
                      about: boxAbout(l, b),
                      shown: shown.contains(b),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryRow extends StatelessWidget {
  const _GalleryRow({
    required this.box,
    required this.name,
    required this.about,
    required this.shown,
  });
  final OfficeBox box;
  final String name;
  final String about;
  final bool shown;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final (tone, icon) = boxLook(box);
    return MergeSemantics(
      child: Semantics(
        button: !shown,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: shown ? null : () => Navigator.of(context).pop(box),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.m,
                vertical: Space.sm,
              ),
              child: Row(
                children: [
                  ToneIcon(icon, tone, size: 40),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: text.titleMedium),
                        const SizedBox(height: Space.xs),
                        Text(about, style: text.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  if (shown)
                    Text(
                      l.boardShown,
                      style: text.bodyMedium?.copyWith(color: Palette.muted),
                    )
                  else
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Palette.ink,
                      ),
                      child: Icon(
                        AppIcons.plus,
                        size: 18,
                        color: Palette.onInk,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
