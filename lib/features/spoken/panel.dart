import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/office_board.dart' show officeBoardOnProvider;
import '../../app/spoken.dart';
import '../../app/theme_mode.dart';
import '../../core/refusal.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart' show AppScrollBehavior;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart' show pageShown;
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../l10n/app_localizations.dart';
import '../protocol/protocol_ui.dart' show prayerClashText;
import 'act.dart';
import 'answers.dart';
import 'ear.dart';
import 'face.dart';
import 'mark.dart';
import 'orders.dart';

/// What happens once the panel has closed.
sealed class SpokenNext {
  const SpokenNext();
}

class SpokenGo extends SpokenNext {
  const SpokenGo(this.path);
  final String path;
}

/// Goes on in a form: some words were missing, or the person wants to change
/// them.
class SpokenForm extends SpokenNext {
  const SpokenForm(this.order);
  final Order order;
}

/// Opens the panel that listens: a card floating at the foot of the screen,
/// as Siri's.
Future<SpokenNext?> showSpokenPanel(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push(_SpokenRoute(context));

class _SpokenRoute extends DialogRoute<SpokenNext> {
  _SpokenRoute(BuildContext context)
    : super(
        context: context,
        barrierColor: Palette.scrim,
        barrierLabel: MaterialLocalizations.of(context)
            .modalBarrierDismissLabel,
        useSafeArea: false,
        themes: InheritedTheme.capture(
          from: context,
          to: Navigator.of(context, rootNavigator: true).context,
        ),
        builder: (_) => const _Place(),
      );

  @override
  Duration get transitionDuration => const Duration(milliseconds: 440);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 220);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final t = CurvedAnimation(
      parent: animation,
      curve: Motion.sheet,
      reverseCurve: Motion.away.flipped,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: t, child: child);
    }
    return AnimatedBuilder(
      animation: t,
      builder: (context, child) => Opacity(
        opacity: t.value.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, 60 * (1 - t.value)),
          child: Transform.scale(
            scale: .92 + .08 * t.value,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        ),
      ),
      child: child,
    );
  }
}

class _Place extends ConsumerWidget {
  const _Place();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
    final phone = isPhoneWidth(context);
    final foot =
        math.max(media.viewInsets.bottom, media.padding.bottom) +
        (phone ? 10 : 20);
    final top = media.padding.top + 20;
    final wide = ref.watch(officeBoardOnProvider) ? 520.0 : 440.0;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(left: 10, right: 10, bottom: foot),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: wide,
            maxHeight: math.max(120, media.size.height - foot - top),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.sheet),
              boxShadow: Elevation.lifted,
            ),
            child: Material(
              color: Palette.sheet,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.sheet),
                side: phone && !Scheme.current.isDark
                    ? BorderSide.none
                    : BorderSide(color: Palette.edge),
              ),
              child: const SpokenPanel(),
            ),
          ),
        ),
      ),
    );
  }
}

sealed class _Stage {
  const _Stage();
}

class _Listening extends _Stage {
  const _Listening();
}

class _Order extends _Stage {
  const _Order(this.order, {required this.pausing, required this.check});
  final Order order;
  final bool pausing;
  final bool check;
}

class _Choose extends _Stage {
  const _Choose(this.options);
  final List<Order> options;
}

class _Answer extends _Stage {
  const _Answer(this.order);
  final ListOrder order;
}

class _Help extends _Stage {
  const _Help();
}

class _Note extends _Stage {
  const _Note(
    this.icon,
    this.color,
    this.title, {
    this.hint = '',
    this.near = const [],
    this.typing = false,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String hint;
  final List<String> near;
  final bool typing;
}

class _Done extends _Stage {
  const _Done(this.words);
  final String words;
}

class SpokenPanel extends ConsumerStatefulWidget {
  const SpokenPanel({super.key});

  @override
  ConsumerState<SpokenPanel> createState() => _SpokenPanelState();
}

class _SpokenPanelState extends ConsumerState<SpokenPanel> {
  late final Ear _ear = ref.read(earProvider);
  _Stage _stage = const _Listening();
  String _words = '';

  AppLocalizations get l => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _listen();
    });
  }

  @override
  void dispose() {
    unawaited(_ear.cancel());
    super.dispose();
  }

  void _show(_Stage s) {
    if (mounted) setState(() => _stage = s);
  }

  void _close([SpokenNext? next]) {
    if (!mounted) return;
    // Only this window: a refusal may already have opened something else.
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop(next);
    }
  }

  void _listen() {
    setState(() {
      _words = '';
      _stage = const _Listening();
    });
    unawaited(
      _ear.listen((
        onWords: (w) {
          if (mounted) setState(() => _words = w);
        },
        onEnd: _heard,
        onFail: _deaf,
      )),
    );
  }

  void _deaf(Deaf why) {
    if (!mounted) return;
    _show(switch (why) {
      Deaf.refused => _Note(
        AppIcons.microphoneSlash,
        Palette.muted,
        l.spokenRefused,
        hint: l.spokenRefusedHint,
        typing: true,
      ),
      Deaf.offline => _Note(
        AppIcons.microphoneSlash,
        Palette.muted,
        l.spokenOffline,
        hint: l.spokenOfflineHint,
        typing: true,
      ),
      Deaf.silence => _Note(
        AppIcons.microphone,
        BoxTone.progress.ink,
        l.spokenSilence,
        hint: l.spokenSilenceHint,
      ),
    });
  }

  void _heard(List<String> heard) {
    if (!mounted) return;
    final world = ref.read(spokenWorldProvider);
    final all = [for (final text in heard) understand(text, world)];
    // The likeliest hearing that makes sense, not the likeliest sound.
    final clear = all.indexWhere((h) => h is HeardOrder && h.sure);
    final some = all.indexWhere((h) => h is! HeardNothing);
    final best = math.max(0, clear >= 0 ? clear : some);
    setState(() => _words = heard[best]);
    _reply(all[best]);
  }

  /// A sentence that was touched or typed.
  void _say(String text) {
    unawaited(_ear.cancel());
    setState(() => _words = text.trim());
    _reply(understand(text, ref.read(spokenWorldProvider)));
  }

  void _reply(Heard h) {
    HapticFeedback.selectionClick();
    final order = switch (h) {
      HeardOrder(:final order) => order,
      HeardChoice(:final options) => options.first,
      _ => null,
    };
    // A module that is off has no spoken order either.
    final page = order == null ? null : spokenPageOf(order);
    if (page != null && !pageShown(ref, l, page)) {
      return _show(_Note(AppIcons.warning, Palette.muted, l.spokenOff));
    }
    switch (h) {
      case HeardOrder(:final order, :final sure):
        _take(order, sure);
      case HeardChoice(:final options):
        _show(_Choose(options));
      case HeardMissing(:final what):
        final (title, hint) = switch (what) {
          Nobody.person => (l.spokenNoPerson, l.spokenNoHint),
          Nobody.waiting => (l.spokenNoWaiting, ''),
          Nobody.visit => (l.spokenNoVisit, ''),
          Nobody.appointment => (l.spokenNoAppointment, l.spokenNoHint),
          Nobody.request => (l.spokenNoRequest, l.spokenNoHint),
          Nobody.folder => (l.spokenNoFolder, l.spokenNoHint),
          Nobody.summon => (l.spokenNoSummon, ''),
          Nobody.time => (l.spokenNoTime, l.spokenNoTimeHint),
          Nobody.what => (l.spokenNoWhat, l.spokenNoWhatHint),
        };
        _show(_Note(AppIcons.question, Palette.accent, title, hint: hint));
      case HeardNothing(:final near):
        _show(
          _Note(
            AppIcons.question,
            Palette.accent,
            l.spokenUnknown,
            hint: l.spokenUnknownHint,
            near: near,
          ),
        );
    }
  }

  void _take(Order o, bool sure) {
    switch (o) {
      case HelpOrder():
        return _show(const _Help());
      case ListOrder():
        return _show(_Answer(o));
      case OpenOrder(:final path):
        return _close(SpokenGo(path));
      case LookOrder(:final night):
        ref
            .read(lookModeProvider.notifier)
            .set(night ? LookMode.night : LookMode.light);
        return _close();
      case FindOrder() || DictateOrder() || AnswerOrder(accept: true):
        return _close(SpokenForm(o));
      case SummonOrder(to: Someone(:final person)) when !person.canBeSummoned:
        return _show(
          _Note(
            AppIcons.warning,
            Palette.urgent,
            l.spokenCannotSummon(person.fullName),
          ),
        );
      default:
        // Anything the ear was not sure of is shown and waits for a yes.
        _show(_Order(o, pausing: o.care == Care.pause && sure, check: !sure));
    }
  }

  Future<void> _run(Order o) async {
    // A refusal is said by the app, at the foot of the page.
    final said = await carryOut(ref, l, o).whenRefused(_close);
    if (!mounted) return;
    if (said == null) return _close();
    HapticFeedback.mediumImpact();
    _show(_Done(said));
  }

  @override
  Widget build(BuildContext context) {
    // The office's lists stay open as long as someone speaks.
    ref.watch(spokenWorldProvider);
    final low = MediaQuery.sizeOf(context).height < 520;
    final stage = _stage;
    final gap = SizedBox(height: low ? Space.s : Space.m);
    final parts = switch (stage) {
      _Listening() => _listening(low),
      _Order() => [
        _Asked(
          key: ObjectKey(stage),
          stage: stage,
          low: low,
          onRun: () => _run(stage.order),
          onForm: () => _close(SpokenForm(stage.order)),
          onClose: _close,
        ),
      ],
      _Choose(:final options) => _choices(options),
      _Answer(:final order) => _answered(order),
      _Help() => _help(),
      _Note() => _note(stage),
      _Done(:final words) => [_Finished(words, onClose: _close)],
    };
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: l.spokenName,
      child: ScrollConfiguration(
        behavior: const AppScrollBehavior(),
        child: AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 280),
          curve: Motion.out,
          alignment: Alignment.bottomCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _top(stage),
                for (final p in parts) ...[gap, p],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _top(_Stage stage) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodyMedium?.copyWith(
      fontSize: 15,
      height: 1.35,
      color: Palette.muted,
    );
    return Row(
      children: [
        const SizedBox(width: Space.xs),
        Expanded(
          child: stage is _Listening
              ? Row(
                  children: [
                    const _Dot(),
                    const SizedBox(width: Space.s),
                    Flexible(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          l.spokenListening,
                          style: quiet?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ],
                )
              : _words.isEmpty
              ? const SizedBox.shrink()
              : Text(
                  l.spokenHeard(_words),
                  textDirection: TextDirection.ltr,
                  textAlign: isArabic(context) ? TextAlign.right : null,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: quiet,
                ),
        ),
        const SizedBox(width: Space.sm),
        SheetRound(icon: AppIcons.x, tooltip: l.close, onPressed: _close),
      ],
    );
  }

  List<Widget> _listening(bool low) => [
    ConstrainedBox(
      constraints: BoxConstraints(minHeight: low ? 0 : 64),
      child: Center(
        heightFactor: 1,
        child: _words.isEmpty
            ? _Big(l.spokenAsk)
            : Semantics(liveRegion: true, child: _Big(_words, french: true)),
      ),
    ),
    if (_words.isEmpty && !low)
      _Sentences(
        title: l.spokenHint,
        list: [
          SpokenExamples.people[0],
          SpokenExamples.people[3],
          SpokenExamples.agenda[0],
        ],
        onSay: _say,
      ),
    Padding(
      padding: low
          ? EdgeInsets.zero
          : const EdgeInsets.only(top: 8, bottom: 12),
      child: Center(
        child: _Orb(
          size: low ? 72 : 104,
          awake: _words.isNotEmpty,
          label: l.spokenStop,
          onTap: () {
            HapticFeedback.selectionClick();
            unawaited(_ear.stop());
          },
        ),
      ),
    ),
  ];

  /// Two people of one name: their faces tell them apart.
  List<Widget> _choices(List<Order> options) {
    final faces = [for (final o in options) faceOf(context, ref, o)];
    return [
      Column(
        children: [
          _Big(l.spokenWhich),
          const SizedBox(height: Space.xs),
          _Verb(faces.first, icon: false),
        ],
      ),
      _ListBox([
        for (final (i, f) in faces.indexed)
          _Row(
            tall: true,
            onTap: () => _take(options[i], true),
            children: [
              if (f.picture case final p?) p(44),
              Expanded(child: _Words(f.title, f.lines.firstOrNull ?? '')),
              const _Caret(),
            ],
          ),
      ]),
    ];
  }

  List<Widget> _answered(ListOrder order) {
    final a = answerTo(context, ref, order);
    final more = a.rows.length - Answer.shown;
    final text = Theme.of(context).textTheme;
    return [
      Semantics(
        liveRegion: true,
        child: Column(
          children: [
            _Big(a.title),
            if (a.sub case final sub?) ...[
              const SizedBox(height: Space.xs),
              Text(
                sub,
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: Palette.muted),
              ),
            ],
          ],
        ),
      ),
      if (a.rows.isNotEmpty)
        _ListBox([
          for (final r in a.rows.take(Answer.shown))
            _Row(
              tall: true,
              children: [
                r.picture,
                Expanded(child: _Words(r.title, r.detail)),
                if (r.mark.isNotEmpty)
                  Text(
                    r.mark,
                    style: text.bodyMedium?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: r.late ? Palette.urgent : Palette.muted,
                    ),
                  ),
              ],
            ),
        ]),
      if (more > 0) _Small(l.spokenMore(more)),
      _Acts(
        PillButton(
          label: l.spokenOpen,
          kind: PillKind.soft,
          height: 50,
          expand: true,
          icon: const SpeakIcon(),
          onPressed: _listen,
        ),
        PillButton(
          label: l.spokenSee,
          height: 50,
          expand: true,
          onPressed: () => _close(SpokenGo(a.path)),
        ),
      ),
    ];
  }

  List<Widget> _help() {
    final height = MediaQuery.sizeOf(context).height;
    return [
      _Big(l.spokenAll),
      ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: height < 520 ? math.max(90, height - 210) : height * .52,
        ),
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (title, list)) in [
                (l.spokenPeople, SpokenExamples.people),
                (l.spokenAgenda, SpokenExamples.agenda),
                (l.spokenWork, SpokenExamples.work),
                (l.spokenMoveAround, SpokenExamples.move),
              ].indexed) ...[
                if (i > 0) const SizedBox(height: Space.card),
                _Sentences(title: title, list: list, onSay: _say),
              ],
            ],
          ),
        ),
      ),
      PillButton(
        label: l.spokenOpen,
        height: 50,
        expand: true,
        icon: const SpeakIcon(),
        onPressed: _listen,
      ),
    ];
  }

  List<Widget> _note(_Note n) {
    final text = Theme.of(context).textTheme;
    return [
      Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
          child: Column(
            children: [
              IconBadge(n.icon, color: n.color, size: 52),
              const SizedBox(height: Space.sm),
              BalancedText(n.title, style: _titleStyle(context)),
              if (n.hint.isNotEmpty) ...[
                const SizedBox(height: Space.s),
                BalancedText(
                  n.hint,
                  style: text.bodyLarge?.copyWith(
                    height: 1.4,
                    color: Palette.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      if (n.near.isNotEmpty) _Sentences(list: n.near, onSay: _say),
      if (n.typing) _Typed(onSay: _say),
      PillButton(
        label: l.spokenAgain,
        height: 50,
        expand: true,
        icon: const SpeakIcon(),
        onPressed: _listen,
      ),
    ];
  }
}

TextStyle? _titleStyle(BuildContext context) =>
    Theme.of(context).textTheme.titleLarge?.copyWith(
      fontSize: 22,
      height: isArabic(context) ? 1.4 : 1.25,
      fontWeight: FontWeight.w700,
      letterSpacing: isArabic(context) ? 0 : -.44,
    );

/// The question, the words, the answer: centred and large.
class _Big extends StatelessWidget {
  const _Big(this.data, {this.french = false});
  final String data;
  final bool french;

  @override
  Widget build(BuildContext context) => Text(
    data,
    textAlign: TextAlign.center,
    textDirection: french ? TextDirection.ltr : null,
    style: _titleStyle(context)?.copyWith(fontSize: 24),
  );
}

class _Small extends StatelessWidget {
  const _Small(this.data, {this.color});
  final String data;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    data,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontSize: 15, color: color ?? Palette.muted),
  );
}

class _Verb extends StatelessWidget {
  const _Verb(this.face, {this.icon = true});
  final Face face;
  final bool icon;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (icon) ...[
        Icon(face.icon, size: 18, color: face.color),
        const SizedBox(width: Space.s),
      ],
      Flexible(
        child: Text(
          face.verb,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(fontWeight: FontWeight.w600, color: face.color),
        ),
      ),
    ],
  );
}

/// Two buttons of the same width.
class _Acts extends StatelessWidget {
  const _Acts(this.first, this.second);
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: first),
      const SizedBox(width: Space.sm),
      Expanded(child: second),
    ],
  );
}

/// One white box, thin lines between its rows.
class _ListBox extends StatelessWidget {
  const _ListBox(this.rows);
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(
      isPhoneWidth(context) ? Radii.boxPhone : Radii.box,
    );
    return Material(
      color: Palette.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: Scheme.current.isDark
            ? BorderSide(color: Palette.boxEdge)
            : BorderSide.none,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0) Container(height: 1, color: Palette.line),
            r,
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.children, this.onTap, this.tall = false});
  final List<Widget> children;
  final VoidCallback? onTap;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: tall ? 66 : 50),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            for (final (i, c) in children.indexed) ...[
              if (i > 0) const SizedBox(width: Space.sm),
              c,
            ],
          ],
        ),
      ),
    );
    return onTap == null
        ? MergeSemantics(child: row)
        : MergeSemantics(
            child: Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: row),
            ),
          );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.title, this.detail);
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: text.bodyLarge?.copyWith(
            height: 1.3,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (detail.isNotEmpty)
          Text(
            detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(height: 1.3, color: Palette.muted),
          ),
      ],
    );
  }
}

class _Caret extends StatelessWidget {
  const _Caret();

  @override
  Widget build(BuildContext context) => Icon(
    isArabic(context) ? AppIcons.caretLeft : AppIcons.caretRight,
    size: 16,
    color: Palette.placeholder,
  );
}

/// Sentences one can also touch.
class _Sentences extends StatelessWidget {
  const _Sentences({this.title, required this.list, required this.onSay});
  final String? title;
  final List<String> list;
  final void Function(String text) onSay;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ar = isArabic(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              title,
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Palette.muted,
              ),
            ),
          ),
          const SizedBox(height: Space.s),
        ],
        _ListBox([
          for (final s in list)
            _Row(
              onTap: () => onSay(s),
              children: [
                Expanded(
                  child: Text(
                    s,
                    textDirection: TextDirection.ltr,
                    textAlign: ar ? TextAlign.right : TextAlign.left,
                    style: text.bodyLarge?.copyWith(
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const _Caret(),
              ],
            ),
        ]),
      ],
    );
  }
}

class _Typed extends StatefulWidget {
  const _Typed({required this.onSay});
  final void Function(String text) onSay;

  @override
  State<_Typed> createState() => _TypedState();
}

class _TypedState extends State<_Typed> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    if (_text.text.trim().isNotEmpty) widget.onSay(_text.text);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _text,
            autofocus: true,
            maxLength: 300,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              hintText: l.spokenTyped,
              counterText: '',
            ),
          ),
        ),
        const SizedBox(width: Space.s),
        ValueListenableBuilder(
          valueListenable: _text,
          builder: (context, v, _) {
            final ready = v.text.trim().isNotEmpty;
            return IconButton(
              tooltip: l.send,
              constraints: const BoxConstraints.tightFor(width: 50, height: 50),
              style: IconButton.styleFrom(
                backgroundColor: Palette.ink,
                foregroundColor: Palette.onInk,
                disabledBackgroundColor: Palette.innerHigh,
                disabledForegroundColor: Palette.muted,
              ),
              onPressed: ready ? _send : null,
              icon: Transform.flip(
                flipX: isArabic(context),
                child: const Icon(AppIcons.paperPlaneTilt, size: 20),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// The red point of a microphone that is open.
class _Dot extends StatefulWidget {
  const _Dot();

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _beat.stop();
    } else if (!_beat.isAnimating) {
      _beat.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(
      begin: 1,
      end: .35,
    ).chain(CurveTween(curve: Curves.easeInOut)).animate(_beat),
    child: Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(color: Palette.redFill, shape: BoxShape.circle),
    ),
  );
}

/// The voice itself, in the colours of the button; it wakes when someone
/// speaks. A tap says that the sentence is over.
class _Orb extends StatefulWidget {
  const _Orb({
    required this.size,
    required this.awake,
    required this.label,
    required this.onTap,
  });
  final double size;
  final bool awake;
  final String label;
  final VoidCallback onTap;

  @override
  State<_Orb> createState() => _OrbState();
}

class _OrbState extends State<_Orb> with TickerProviderStateMixin {
  late final _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final _speak = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final _wake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: widget.awake ? 1 : 0,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ring.stop();
      _speak.stop();
    } else if (!_ring.isAnimating) {
      _ring.repeat();
      _speak.repeat();
    }
  }

  @override
  void didUpdateWidget(_Orb old) {
    super.didUpdateWidget(old);
    widget.awake ? _wake.forward() : _wake.reverse();
  }

  @override
  void dispose() {
    _ring.dispose();
    _speak.dispose();
    _wake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Pressable(
    radius: Radii.chip,
    semanticLabel: widget.label,
    onTap: widget.onTap,
    child: CustomPaint(
      painter: _RingPainter(_ring, Palette.gold),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: spokenColors(),
        ),
        child: CustomPaint(
          painter: _VoicePainter(
            _speak,
            _wake,
            BoxTone.onFill,
            widget.size / 104,
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.t, this.color) : super(repaint: t);
  final Animation<double> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = Curves.easeOut.transform(t.value);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2 * (1 + .28 * v),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: .55 * (1 - v)),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color;
}

class _VoicePainter extends CustomPainter {
  _VoicePainter(this.t, this.wake, this.color, this.scale)
    : super(repaint: Listenable.merge([t, wake]));
  final Animation<double> t;
  final Animation<double> wake;
  final Color color;
  final double scale;

  static const _bars = [14.0, 28.0, 42.0, 24.0, 34.0, 16.0];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final center = size.center(Offset.zero);
    for (final (i, h) in _bars.indexed) {
      final beat = .7 + .3 * math.sin(2 * math.pi * (t.value + i * .23));
      final height = 8 + (h * beat - 8) * Curves.ease.transform(wake.value);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset((i - 2.5) * 12 * scale, 0),
            width: 6 * scale,
            height: math.max(6, height) * scale,
          ),
          Radius.circular(3 * scale),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_VoicePainter old) =>
      old.color != color || old.scale != scale;
}

/// What was understood, before it happens.
class _Asked extends ConsumerStatefulWidget {
  const _Asked({
    super.key,
    required this.stage,
    required this.low,
    required this.onRun,
    required this.onForm,
    required this.onClose,
  });
  final _Order stage;
  final bool low;
  final Future<void> Function() onRun;
  final VoidCallback onForm;
  final VoidCallback onClose;

  @override
  ConsumerState<_Asked> createState() => _AskedState();
}

class _AskedState extends ConsumerState<_Asked>
    with SingleTickerProviderStateMixin {
  /// Left to change one's mind before a simple order starts.
  late final _pause = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
    // Time to change one's mind is not a decoration.
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (!widget.stage.pausing) return;
    _pause
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _go();
      })
      ..forward();
  }

  @override
  void dispose() {
    _pause.dispose();
    super.dispose();
  }

  void _go() {
    // Cancelled in the very last moment: the window is already leaving.
    if (_busy || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _pause.stop();
    setState(() => _busy = true);
    unawaited(widget.onRun());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final o = widget.stage.order;
    final f = faceOf(context, ref, o);
    final hours = hoursOf(o);
    final clash = hours == null
        ? null
        : prayerClashText(ref, context, hours.$1, hours.$2);
    final unfinished = o is AddOrder && o.start == null;
    final changes = (o is AddOrder || o is InstructOrder) && !unfinished;
    final words = Column(
      crossAxisAlignment: widget.low
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (widget.low)
          Text(f.title, style: _titleStyle(context))
        else
          Text(
            f.title,
            textAlign: TextAlign.center,
            style: _titleStyle(context),
          ),
        for (final (i, line) in f.lines.indexed) ...[
          const SizedBox(height: Space.xs),
          Text(
            line,
            textAlign: widget.low ? null : TextAlign.center,
            style: text.bodyLarge?.copyWith(
              height: 1.4,
              fontWeight: i == 0 ? FontWeight.w500 : FontWeight.w400,
              color: i == 0 ? Palette.text : Palette.muted,
            ),
          ),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
            child: Column(
              children: [
                if (f.verb.isNotEmpty) ...[
                  _Verb(f),
                  SizedBox(height: widget.low ? Space.s : Space.m),
                ],
                if (widget.low)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (f.picture case final p?) ...[
                        p(84),
                        const SizedBox(width: Space.m),
                      ],
                      Flexible(child: words),
                    ],
                  )
                else ...[
                  if (f.picture case final p?) ...[
                    p(84),
                    const SizedBox(height: Space.sm),
                  ],
                  words,
                ],
              ],
            ),
          ),
        ),
        if (clash != null) ...[
          const SizedBox(height: Space.s),
          _Small(l.spokenClash, color: Palette.urgent),
        ] else if (widget.stage.check) ...[
          const SizedBox(height: Space.s),
          _Small(l.spokenCheck),
        ],
        const SizedBox(height: Space.m),
        if (widget.stage.pausing)
          _Acts(
            PillButton(
              label: l.cancel,
              kind: PillKind.soft,
              height: 50,
              expand: true,
              onPressed: _busy ? null : widget.onClose,
            ),
            PillButton(
              label: l.spokenNow,
              height: 50,
              expand: true,
              busy: _busy,
              icon: _Countdown(_pause),
              onPressed: _go,
            ),
          )
        else
          _Acts(
            PillButton(
              label: changes ? l.edit : l.cancel,
              kind: PillKind.soft,
              height: 50,
              expand: true,
              onPressed: _busy
                  ? null
                  : changes
                  ? widget.onForm
                  : widget.onClose,
            ),
            PillButton(
              label: unfinished ? l.spokenPickTime : l.spokenConfirm,
              height: 50,
              expand: true,
              busy: _busy,
              onPressed: clash != null
                  ? null
                  : unfinished
                  ? widget.onForm
                  : _go,
            ),
          ),
      ],
    );
  }
}

/// The seconds left, and a ring that empties.
class _Countdown extends StatelessWidget {
  const _Countdown(this.t);
  final Animation<double> t;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 28,
    child: CustomPaint(
      painter: _CountPainter(t, Palette.onInk),
      child: Center(
        child: AnimatedBuilder(
          animation: t,
          builder: (context, _) => ExcludeSemantics(
            child: Text(
              '${(3 * (1 - t.value)).ceil()}',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 13,
                height: 1,
                fontWeight: FontWeight.w700,
                color: Palette.onInk,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CountPainter extends CustomPainter {
  _CountPainter(this.t, this.color) : super(repaint: t);
  final Animation<double> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Rect.fromCircle(center: size.center(Offset.zero), radius: 12);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      box,
      0,
      2 * math.pi,
      false,
      pen..color = color.withValues(alpha: .3),
    );
    if (t.value < 1) {
      canvas.drawArc(
        box,
        -math.pi / 2,
        2 * math.pi * (1 - t.value),
        false,
        pen..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_CountPainter old) => old.color != color;
}

/// Said, then gone.
class _Finished extends StatefulWidget {
  const _Finished(this.words, {required this.onClose});
  final String words;
  final VoidCallback onClose;

  @override
  State<_Finished> createState() => _FinishedState();
}

class _FinishedState extends State<_Finished> {
  late final Timer _farewell = Timer(
    const Duration(milliseconds: 2200),
    widget.onClose,
  );

  @override
  void initState() {
    super.initState();
    _farewell;
  }

  @override
  void dispose() {
    _farewell.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 30),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: .6, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 400),
            curve: Motion.spring,
            builder: (context, v, child) =>
                Transform.scale(scale: v, child: child),
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: BoxTone.done.fill,
              ),
              child: const Icon(
                AppIcons.check,
                size: 34,
                color: BoxTone.onFill,
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          BalancedText(widget.words, style: _titleStyle(context)),
        ],
      ),
    ),
  );
}
