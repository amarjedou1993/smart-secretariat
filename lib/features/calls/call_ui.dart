import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show moduleOnProvider;
import '../../app/calls.dart';
import '../../app/providers.dart';
import '../../app/staff.dart' show staffPeopleProvider;
import '../../core/device_presence.dart';
import '../../core/photo.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart' show officeName;
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

const _answer = Color(0xFF3FA372);

/// The person behind a line (null for a secretariat's desk line).
final linePersonProvider = Provider.family<Person?, String>((ref, line) {
  final people = ref.watch(staffPeopleProvider).value ?? const <Person>[];
  return people.where((p) => p.id == line).firstOrNull;
});

/// The name to show for a line: the desk's name in the reader's language,
/// else the name the caller gave.
String lineName(AppLocalizations l, String line, String fallback) =>
    switch (line) {
      'desk-minister' => l.callDeskMinister,
      'desk-sg' => l.callDeskSg,
      _ => officeName(l, fallback),
    };

String callEndText(
  AppLocalizations l,
  CallStatus? s, {
  required bool outgoing,
}) => switch (s) {
  CallStatus.declined => outgoing ? l.callDeclined : l.callEnded,
  CallStatus.missed => outgoing ? l.callNoAnswer : l.callEnded,
  CallStatus.busy => l.callBusy,
  CallStatus.cancelled => l.callCancelled,
  _ => l.callEnded,
};

String clockOf(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
}

/// A round portrait for a line: the person's photo, or the desk's icon.
class LineAvatar extends ConsumerWidget {
  const LineAvatar({
    super.key,
    required this.line,
    required this.name,
    this.size = 48,
  });
  final String line;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(linePersonProvider(line));
    if (p == null && line.startsWith('desk-')) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.surfaceHigh,
          border: Border.all(color: Palette.gold.withValues(alpha: .6)),
        ),
        child: Icon(
          PhosphorIconsLight.headset,
          color: Palette.gold,
          size: size * .45,
        ),
      );
    }
    return GoldAvatar(
      initials: p?.initials ?? (name.isEmpty ? '?' : name[0]),
      size: size,
      photo: photoProvider(p?.photoUrl),
    );
  }
}

/// Wraps the whole app: rings for incoming calls and shows the call screen
/// over any page, or a small pill once reduced.
class CallHost extends ConsumerStatefulWidget {
  const CallHost({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<CallHost> createState() => _CallHostState();
}

class _CallHostState extends ConsumerState<CallHost> {
  @override
  Widget build(BuildContext context) {
    ref.watch(incomingCallsProvider);
    ref.listen(callControllerProvider, (prev, next) {
      if (next?.phase == CallPhase.incoming && prev?.call.id != next?.call.id) {
        final l = AppLocalizations.of(context);
        ref
            .read(devicePresenceProvider)
            .notify(
              l.callIncoming,
              lineName(l, next!.call.fromLine, next.call.fromName),
            );
      }
    });
    final s = ref.watch(callControllerProvider);
    return Stack(
      children: [
        widget.child,
        if (s != null)
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: s.minimized
                  ? Align(
                      key: const ValueKey('pill'),
                      alignment: Alignment.topCenter,
                      child: SafeArea(child: _CallPill(session: s)),
                    )
                  : _CallPanel(key: const ValueKey('panel'), session: s),
            ),
          ),
      ],
    );
  }
}

class _CallPanel extends ConsumerWidget {
  const _CallPanel({super.key, required this.session});
  final CallSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = session;
    final c = ref.read(callControllerProvider.notifier);
    final name = lineName(l, s.otherLine, s.otherName);
    final ringing =
        s.phase == CallPhase.incoming || s.phase == CallPhase.dialing;
    final status = switch (s.phase) {
      CallPhase.incoming => l.callIncoming,
      CallPhase.dialing => l.callDialing,
      CallPhase.connecting => l.callConnecting,
      CallPhase.live => null,
      CallPhase.ended => callEndText(l, s.endedAs, outgoing: s.outgoing),
    };

    return Material(
      type: MaterialType.transparency,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xF00A2C22), Color(0xFA03130E)],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Padding(
                          padding: const EdgeInsets.all(Space.l),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _Pulse(
                                on: ringing,
                                child: LineAvatar(
                                  line: s.otherLine,
                                  name: name,
                                  size: 152,
                                ),
                              ),
                              const SizedBox(height: Space.l),
                              NameText(
                                name,
                                maxLines: 2,
                                style: const TextStyle(
                                  fontFamily: Fonts.serif,
                                  fontSize: 30,
                                  color: Palette.text,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: Space.s),
                              if (status != null)
                                Text(
                                  status,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: s.phase == CallPhase.ended
                                        ? Palette.gold
                                        : Palette.muted,
                                  ),
                                )
                              else
                                _Elapsed(since: s.liveSince!, size: 21),
                              const SizedBox(height: Space.xxl),
                              if (s.phase == CallPhase.incoming)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _RoundAction(
                                      icon: PhosphorIconsFill.phoneX,
                                      label: l.callDecline,
                                      color: Palette.alert,
                                      onTap: c.decline,
                                    ),
                                    const SizedBox(width: Space.xxl),
                                    _RoundAction(
                                      icon: PhosphorIconsFill.phone,
                                      label: l.callAnswer,
                                      color: _answer,
                                      onTap: c.answer,
                                    ),
                                  ],
                                )
                              else if (s.phase != CallPhase.ended)
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: Space.l,
                                  runSpacing: Space.l,
                                  children: [
                                    _RoundAction(
                                      icon: s.muted
                                          ? PhosphorIconsFill.microphoneSlash
                                          : PhosphorIconsLight.microphone,
                                      label: l.callMute,
                                      selected: s.muted,
                                      onTap: c.toggleMute,
                                    ),
                                    _RoundAction(
                                      icon: s.speaker
                                          ? PhosphorIconsFill.speakerHigh
                                          : PhosphorIconsLight.speakerLow,
                                      label: l.callSpeaker,
                                      selected: s.speaker,
                                      onTap: c.toggleSpeaker,
                                    ),
                                    _RoundAction(
                                      icon: PhosphorIconsFill.phoneX,
                                      label: l.callHangUp,
                                      color: Palette.alert,
                                      onTap: c.hangUp,
                                    ),
                                  ],
                                )
                              else
                                const SizedBox(height: 96),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (s.phase == CallPhase.live ||
                    s.phase == CallPhase.connecting ||
                    s.phase == CallPhase.dialing)
                  PositionedDirectional(
                    top: Space.m,
                    end: Space.m,
                    child: _RoundAction(
                      icon: PhosphorIconsLight.arrowsIn,
                      label: l.callMinimize,
                      size: 48,
                      showLabel: false,
                      onTap: () => c.minimize(true),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The call, reduced to a pill at the top while the person works.
class _CallPill extends ConsumerWidget {
  const _CallPill({required this.session});
  final CallSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = session;
    final c = ref.read(callControllerProvider.notifier);
    final name = lineName(l, s.otherLine, s.otherName);
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Material(
        color: Palette.surfaceTop,
        elevation: 0,
        shape: StadiumBorder(
          side: BorderSide(color: _answer.withValues(alpha: .8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => c.minimize(false),
          child: Semantics(
            button: true,
            label: l.callOpen,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48, maxWidth: 420),
              padding: const EdgeInsetsDirectional.only(
                start: Space.s,
                end: Space.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LineAvatar(line: s.otherLine, name: name, size: 32),
                  const SizedBox(width: Space.s),
                  Flexible(
                    child: NameText(
                      name,
                      style: const TextStyle(fontSize: 15, color: Palette.text),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  if (s.liveSince != null)
                    _Elapsed(since: s.liveSince!, size: 15, color: _answer)
                  else
                    Text(
                      l.callConnecting,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Palette.muted,
                      ),
                    ),
                  const SizedBox(width: Space.xs),
                  IconButton(
                    onPressed: c.hangUp,
                    icon: const Icon(
                      PhosphorIconsFill.phoneX,
                      color: Palette.alert,
                      size: 20,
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

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.selected = false,
    this.size = 72,
    this.showLabel = true,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool selected;
  final double size;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? (selected ? Palette.text : Palette.surfaceHigh);
    final fg = color != null
        ? Colors.white
        : (selected ? Palette.night : Palette.text);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: bg,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, color: fg, size: size * .4),
              ),
            ),
          ),
          if (showLabel) ...[
            const SizedBox(height: Space.s),
            Text(
              label,
              style: const TextStyle(fontSize: 13, color: Palette.muted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Soft gold rings that grow out of the portrait while a call rings.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.on, required this.child});
  final bool on;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    if (widget.on) _c.repeat();
  }

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    if (widget.on && !_c.isAnimating) _c.repeat();
    if (!widget.on && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 232,
    height: 232,
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, child) => CustomPaint(
        painter: widget.on ? _Rings(_c.value) : null,
        child: child,
      ),
      child: Center(child: widget.child),
    ),
  );
}

class _Rings extends CustomPainter {
  const _Rings(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (final k in [0.0, .5]) {
      final v = (t + k) % 1;
      canvas.drawCircle(
        c,
        76 + 40 * v,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Palette.gold.withValues(alpha: .5 * (1 - v)),
      );
    }
  }

  @override
  bool shouldRepaint(_Rings old) => old.t != t;
}

/// mm:ss since the call was answered, ticking every second.
class _Elapsed extends ConsumerStatefulWidget {
  const _Elapsed({required this.since, required this.size, this.color});
  final DateTime since;
  final double size;
  final Color? color;

  @override
  ConsumerState<_Elapsed> createState() => _ElapsedState();
}

class _ElapsedState extends ConsumerState<_Elapsed> {
  late final Timer _t = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.read(clockProvider)().difference(widget.since);
    return Text(
      clockOf(d.isNegative ? Duration.zero : d),
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontFamily: Fonts.serif,
        fontSize: widget.size,
        color: widget.color ?? Palette.gold,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// « Appeler » on a person's card, for those who may place calls.
class CallButton extends ConsumerWidget {
  const CallButton({super.key, required this.person});
  final Person person;

  /// Whether the signed-in account may call [person].
  static bool shows(WidgetRef ref, Person person) {
    final user = ref.watch(currentUserProvider).value;
    return user != null &&
        ref.watch(moduleOnProvider(AppModule.calls)) &&
        canPlaceCalls(user.role) &&
        user.personId != person.id;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!shows(ref, person)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return PillButton(
      label: l.callAction,
      kind: PillKind.outline,
      icon: const Icon(PhosphorIconsLight.phone, size: 20),
      expand: true,
      onPressed: () {
        Navigator.of(context).maybePop();
        ref
            .read(callControllerProvider.notifier)
            .call(line: person.id, name: person.fullName);
      },
    );
  }
}
