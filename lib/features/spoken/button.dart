import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/calls.dart' show callControllerProvider;
import '../../app/spoken.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/modal.dart' show isLowScreen;
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../agenda/appointment_editor.dart';
import '../search/command_palette.dart';
import '../staff/instructions_screen.dart' show showNewInstruction;
import '../staff/staff_ui.dart' show showAudienceDecision;
import 'mark.dart';
import 'orders.dart';
import 'panel.dart';

/// Shown to the Minister and the SG; the microphone belongs to a call as
/// long as it lasts.
final spokenButtonProvider = Provider<bool>(
  (ref) =>
      ref.watch(maySpeakProvider) && ref.watch(callControllerProvider) == null,
);

/// Listens, then goes on where the order leads: a page, or a form.
Future<void> speak(BuildContext context) async {
  HapticFeedback.mediumImpact();
  final router = GoRouter.of(context);
  final host = Navigator.of(context, rootNavigator: true).context;
  final next = await showSpokenPanel(context);
  if (!host.mounted) return;
  switch (next) {
    case null:
      return;
    case SpokenGo(:final path):
      router.go(path);
    case SpokenForm(:final order):
      switch (order) {
        case final AddOrder o:
          await showAppointmentEditor(
            host,
            start: o.start ?? o.day,
            preset: (
              visitorName: o.name,
              categoryId: o.categoryId,
              subject: o.subject,
              urgent: o.urgent,
            ),
          );
        case final InstructOrder o:
          await showNewInstruction(
            host,
            preset: (to: o.to, title: o.title, urgent: o.urgent, due: o.due),
          );
        case DictateOrder():
          await showNewInstruction(host, spoken: true);
        case AnswerOrder(:final request):
          await showAudienceDecision(host, request, AudienceStatus.accepted);
        case FindOrder(:final text):
          await showCommandPalette(host, text: text);
        default:
      }
  }
}

/// Where the button was left: an edge, and how far down the free height.
/// Null: in its own place.
typedef SpokenSpot = ({bool left, double down});

final spokenSpotProvider = NotifierProvider<SpokenSpotKeeper, SpokenSpot?>(
  SpokenSpotKeeper.new,
);

class SpokenSpotKeeper extends Notifier<SpokenSpot?> {
  static const _key = 'spoken_spot';

  @override
  SpokenSpot? build() {
    _restore();
    return null;
  }

  Future<void> _restore() async {
    try {
      final kept = (await SharedPreferences.getInstance()).getString(_key);
      if (kept == null || state != null) return;
      if (jsonDecode(kept) case {
        'left': final bool left,
        'down': final num down,
      }) {
        state = (left: left, down: down.toDouble().clamp(0, 1));
      }
    } on Object {
      // No storage (tests): in its own place.
    }
  }

  void set(SpokenSpot? spot) {
    state = spot;
    SharedPreferences.getInstance()
        .then(
          (p) => spot == null
              ? p.remove(_key)
              : p.setString(
                  _key,
                  jsonEncode({'left': spot.left, 'down': spot.down}),
                ),
        )
        .ignore();
  }
}

/// Where the round button stands beside the tab bar, and what the bar leaves
/// to it.
abstract final class SpokenPlace {
  static const _barWidth = 560.0;
  static const _gap = 8.0;

  static double size(BuildContext context) => switch (context) {
    _ when isLowScreen(context) => 50,
    _ when MediaQuery.sizeOf(context).width < 1000 => 62,
    _ => 64,
  };

  /// From the end of the screen, and from its foot. [across]: the width
  /// really there, known a moment before the screen's own while it turns.
  static Offset home(BuildContext context, [double? across]) {
    final media = MediaQuery.of(context);
    final width = across ?? media.size.width;
    final foot = media.viewPadding.bottom;
    if (width >= 1000) return Offset(28, 28 + foot);
    return Offset(
      // Beside a bar that is centred, the pair is centred too.
      math.max(Space.m, (width - _barWidth - _gap - size(context)) / 2),
      (isLowScreen(context) ? Space.s : Space.sm) + foot,
    );
  }

  /// What the tab bar gives up at its end.
  static double besideBar(BuildContext context, double across) =>
      home(context, across).dx + size(context) + _gap;

  /// What stands at the foot of the page is never covered.
  static double foot(BuildContext context) {
    final media = MediaQuery.of(context);
    return media.viewPadding.bottom +
        (media.size.width >= 1000
            ? Space.m
            : isLowScreen(context)
            ? 70
            : 86);
  }
}

/// « Parler »: one round button over every page. It can be dragged and stays
/// at the edge where it is let go, as on an iPhone. Fills its [Stack].
class SpokenButton extends ConsumerStatefulWidget {
  const SpokenButton({super.key});

  @override
  ConsumerState<SpokenButton> createState() => _SpokenButtonState();
}

class _SpokenButtonState extends ConsumerState<SpokenButton> {
  static const _edge = 16.0;

  /// Let go this near its own place, it goes back into it.
  static const _homeward = 56.0;

  /// While the finger holds it: its left and top.
  Offset? _drag;
  bool _down = false;
  bool _focus = false;

  Offset _home(Size area, double size) {
    final h = SpokenPlace.home(context);
    return Offset(
      Directionality.of(context) == TextDirection.rtl
          ? h.dx
          : area.width - h.dx - size,
      area.height - h.dy - size,
    );
  }

  double _room(Size area, double size) =>
      math.max(1, area.height - _top - SpokenPlace.foot(context) - size);
  double get _top => MediaQuery.viewPaddingOf(context).top + _edge;

  Offset _at(Size area, double size, SpokenSpot? spot) => spot == null
      ? _home(area, size)
      : Offset(
          spot.left ? _edge : area.width - _edge - size,
          _top + spot.down * _room(area, size),
        );

  void _letGo(Size area, double size) {
    final at = _drag;
    if (at == null) return;
    setState(() {
      _drag = null;
      _down = false;
    });
    HapticFeedback.selectionClick();
    ref
        .read(spokenSpotProvider.notifier)
        .set(
          (at - _home(area, size)).distance < _homeward
              ? null
              : (
                  left: at.dx + size / 2 < area.width / 2,
                  down: ((at.dy - _top) / _room(area, size)).clamp(0, 1),
                ),
        );
  }

  /// The arrows move it too; the Home key brings it back.
  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final now = ref.read(spokenSpotProvider);
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final (left, down) = now == null ? (!ltr, 1.0) : (now.left, now.down);
    final SpokenSpot? next;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        next = (left: true, down: down);
      case LogicalKeyboardKey.arrowRight:
        next = (left: false, down: down);
      case LogicalKeyboardKey.arrowUp:
        next = (left: left, down: math.max(0, down - .1));
      case LogicalKeyboardKey.arrowDown:
        next = (left: left, down: math.min(1, down + .1));
      case LogicalKeyboardKey.home:
        next = null;
      default:
        return KeyEventResult.ignored;
    }
    ref.read(spokenSpotProvider.notifier).set(next);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final spot = ref.watch(spokenSpotProvider);
    final size = SpokenPlace.size(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return LayoutBuilder(
      builder: (context, box) {
        final area = box.biggest;
        final at = _drag ?? _at(area, size, spot);
        final held = _drag != null;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: held || still
                  ? Duration.zero
                  : const Duration(milliseconds: 450),
              curve: Motion.sheet,
              left: at.dx,
              top: at.dy,
              width: size,
              height: size,
              child: Focus(
                onKeyEvent: _onKey,
                canRequestFocus: false,
                child: FocusableActionDetector(
                  mouseCursor: held
                      ? SystemMouseCursors.grabbing
                      : SystemMouseCursors.click,
                  onShowFocusHighlight: (v) => setState(() => _focus = v),
                  actions: {
                    ActivateIntent: CallbackAction<ActivateIntent>(
                      onInvoke: (_) => speak(context),
                    ),
                  },
                  child: Semantics(
                    button: true,
                    label: l.spokenOpen,
                    onTap: () => speak(context),
                    child: GestureDetector(
                      excludeFromSemantics: true,
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) => setState(() => _down = true),
                      onTapCancel: () => setState(() => _down = false),
                      onTapUp: (_) => setState(() => _down = false),
                      onTap: () => speak(context),
                      // It stays under the finger from the first move.
                      dragStartBehavior: DragStartBehavior.down,
                      onPanStart: (_) => setState(() => _drag = at),
                      onPanUpdate: (d) => setState(() {
                        final to = (_drag ?? at) + d.delta;
                        _drag = Offset(
                          to.dx.clamp(4, area.width - size - 4),
                          to.dy.clamp(4, area.height - size - 4),
                        );
                      }),
                      onPanEnd: (_) => _letGo(area, size),
                      onPanCancel: () => setState(() => _drag = null),
                      child: AnimatedScale(
                        scale: held
                            ? 1.1
                            : _down
                            ? .93
                            : 1,
                        duration: still
                            ? Duration.zero
                            : const Duration(milliseconds: 250),
                        curve: Motion.out,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: spokenColors(),
                            border: _focus
                                ? Border.all(color: Palette.text, width: 3)
                                : null,
                            boxShadow: held || wide || spot != null
                                ? Elevation.lifted
                                : Elevation.bar,
                          ),
                          child: Center(
                            child: SpeakIcon(
                              size: size < 60 ? 26 : 30,
                              color: BoxTone.onFill,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The same button standing still in a row of others.
class SpokenRound extends StatelessWidget {
  const SpokenRound({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).spokenOpen,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    onPressed: () => speak(context),
    icon: Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: spokenColors(),
      ),
      child: const Center(child: SpeakIcon(size: 24, color: BoxTone.onFill)),
    ),
  );
}
