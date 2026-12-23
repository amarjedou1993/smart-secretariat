import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show moduleOnProvider;
import '../../app/calls.dart';
import '../../app/providers.dart';
import '../../app/staff.dart' show staffPeopleProvider;
import '../../core/device_presence.dart';
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart' show officeName;
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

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
  final minutes = d.inMinutes.remainder(60).toString();
  final m = d.inHours > 0 ? minutes.padLeft(2, '0') : minutes;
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
          border: boxEdge(),
        ),
        child: Icon(AppIcons.headset, color: Palette.text, size: size * .45),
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
    // The caller's function under the name: « Secrétaire général ».
    final person = ref.watch(linePersonProvider(s.otherLine));
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final role = person == null ? null : (ar ? person.titleAr : person.titleFr);
    final ringing =
        s.phase == CallPhase.incoming || s.phase == CallPhase.dialing;
    final status = switch (s.phase) {
      CallPhase.incoming => l.callIncoming,
      CallPhase.dialing => l.callDialing,
      CallPhase.connecting => l.callConnecting,
      CallPhase.live => null,
      CallPhase.ended => callEndText(l, s.endedAs, outgoing: s.outgoing),
    };

    final live = s.phase == CallPhase.live;

    // As on an iPhone: a dark, warm, blurred page of its own; what happens
    // and who it is at the top, the round glass keys within the thumb's
    // reach. The blur is painted once, not filtered on every frame.
    Widget key(
      IconData icon,
      String label,
      VoidCallback onTap, {
      Color? color,
      bool selected = false,
    }) => Expanded(
      child: _RoundAction(
        icon: icon,
        label: label,
        color: color,
        selected: selected,
        onTap: onTap,
      ),
    );

    final Widget? actions = switch (s.phase) {
      CallPhase.incoming => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          key(
            AppIconsFill.phoneX,
            l.callDecline,
            c.decline,
            color: Palette.redFill,
          ),
          const Expanded(child: SizedBox.shrink()),
          key(
            AppIconsFill.phone,
            l.callAnswer,
            c.answer,
            color: Palette.callGreen,
          ),
        ],
      ),
      CallPhase.ended => null,
      _ => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              key(
                AppIconsFill.speakerHigh,
                l.callSpeaker,
                c.toggleSpeaker,
                selected: s.speaker,
              ),
              key(AppIcons.arrowsIn, l.callMinimize, () => c.minimize(true)),
              key(
                AppIconsFill.microphoneSlash,
                l.callMute,
                c.toggleMute,
                selected: s.muted,
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Row(
            children: [
              const Expanded(child: SizedBox.shrink()),
              key(
                AppIconsFill.phoneX,
                l.callHangUp,
                c.hangUp,
                color: Palette.redFill,
              ),
              const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ],
      ),
    };

    const soft = TextStyle(
      fontFamily: Fonts.sans,
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: Palette.callSoft,
    );

    Widget who({required bool low}) => Semantics(
      liveRegion: true,
      label: live ? l.callLiveWith(name) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status != null)
            Text(status, textAlign: TextAlign.center, style: soft)
          else
            _Elapsed(since: s.liveSince!, size: 18, color: Palette.callSoft),
          const SizedBox(height: Space.xs),
          NameText(
            name,
            maxLines: 2,
            center: true,
            style: TextStyle(
              fontFamily: Fonts.sans,
              fontSize: low ? 26 : 34,
              fontWeight: FontWeight.w700,
              letterSpacing: -.5,
              color: Palette.callText,
              height: headLine(context, 1.15),
            ),
          ),
          if (role != null && role.isNotEmpty) ...[
            const SizedBox(height: Space.s),
            Text(
              role,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: soft.copyWith(fontSize: 16),
            ),
          ],
        ],
      ),
    );

    Widget portrait(double size) => _Pulse(
      on: ringing,
      size: size,
      child: LineAvatar(line: s.otherLine, name: name, size: size),
    );

    return Material(
      color: Palette.callBottom.first,
      child: CustomPaint(
        painter: const _CallBackdrop(),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              // A phone on its side: who on one half, the keys on the other.
              final low = box.maxHeight < 500 && box.maxWidth > 560;
              final keys = ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: actions ?? const SizedBox(height: 96),
              );
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Space.l,
                      vertical: low ? Space.m : Space.xl,
                    ),
                    child: low
                        ? Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [portrait(96), who(low: true)],
                                ),
                              ),
                              const SizedBox(width: Space.l),
                              Expanded(child: Center(child: keys)),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              who(low: false),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: Space.l,
                                ),
                                child: portrait(144),
                              ),
                              keys,
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The blurred page behind a call: warm browns melting into each other.
class _CallBackdrop extends CustomPainter {
  const _CallBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    void wash(Gradient g) =>
        canvas.drawRect(r, Paint()..shader = g.createShader(r));
    wash(const LinearGradient(colors: Palette.callTop));
    wash(
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Palette.callBottom.first.withValues(alpha: 0),
          Palette.callBottom.first,
        ],
        stops: const [.35, 1],
      ),
    );
    void glow(Alignment at, double radius, Color c, double a) => wash(
      RadialGradient(
        center: at,
        radius: radius,
        colors: [
          c.withValues(alpha: a),
          c.withValues(alpha: 0),
        ],
      ),
    );
    glow(const Alignment(.1, -.15), 1.1, Palette.callGlow, .9);
    glow(const Alignment(1, -.55), .9, Palette.callLight, .7);
    glow(const Alignment(1, .55), 1, Palette.callBottom.last, .9);
  }

  @override
  bool shouldRepaint(_CallBackdrop old) => false;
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
        color: Palette.island,
        shape: const StadiumBorder(),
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
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Palette.callText,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  if (s.liveSince != null)
                    _Elapsed(
                      since: s.liveSince!,
                      size: 15,
                      color: Palette.islandGreen,
                    )
                  else
                    Text(
                      l.callConnecting,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Palette.callSoft,
                      ),
                    ),
                  const SizedBox(width: Space.xs),
                  IconButton(
                    onPressed: c.hangUp,
                    icon: Icon(
                      AppIconsFill.phoneX,
                      color: Palette.redFill,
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
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool selected;

  static const size = 76.0;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? (selected ? Palette.callKeyOn : Palette.callKey);
    final fg = color == null && selected ? Palette.callOnKey : Palette.callText;
    return Semantics(
      button: true,
      toggled: color == null && selected ? true : null,
      label: label,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: bg,
            shape: CircleBorder(
              side: color == null && !selected
                  ? const BorderSide(color: Palette.callRim)
                  : BorderSide.none,
            ),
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
          ...[
            const SizedBox(height: Space.s),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Fonts.sans,
                fontSize: 14,
                height: 1.2,
                color: Palette.callText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Soft white rings that grow out of the portrait while a call rings.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.on, required this.child, required this.size});
  final double size;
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
    width: widget.size + 64,
    height: widget.size + 64,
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
        size.width / 2 - 32 + 32 * v,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Palette.callText.withValues(alpha: .35 * (1 - v)),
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
    if (!shows(ref, person)) return SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return PillButton(
      label: l.callAction,
      kind: PillKind.outline,
      icon: Icon(AppIcons.phone, size: 20),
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

/// The green round of a line one may call: a look only, the row or the
/// button around it takes the tap.
class CallRound extends StatelessWidget {
  const CallRound({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(shape: BoxShape.circle, color: Palette.okSoft),
    child: Icon(AppIconsFill.phone, size: 18, color: Palette.ok),
  );
}
