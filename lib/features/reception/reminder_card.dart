import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart' show clockProvider;
import '../../app/speeches.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/modal.dart' show isPhoneWidth;
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import 'reception_ui.dart';

/// What starts soon.
class Reminder {
  const Reminder({
    required this.key,
    required this.event,
    required this.alert,
    required this.lead,
    this.category,
  });

  /// One per event and per start time: an event that moves reminds again.
  final String key;
  final SharedEvent event;
  final AlertType alert;

  /// Minutes between the reminder and the event.
  final int lead;
  final VisitorCategory? category;
}

/// « Dans 10 min »: the event about to start, with a ring that empties as
/// the time runs, and what is needed at hand, the speech above all.
class ReminderCard extends ConsumerStatefulWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.onDone,
    required this.onSnooze,
    required this.onRead,
  });
  final Reminder reminder;
  final VoidCallback onDone;
  final VoidCallback onSnooze;
  final ValueChanged<Speech> onRead;

  @override
  ConsumerState<ReminderCard> createState() => _ReminderCardState();
}

class _ReminderCardState extends ConsumerState<ReminderCard>
    with SingleTickerProviderStateMixin {
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..forward();
  late final Timer _second = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _second.isActive;
  }

  @override
  void dispose() {
    _second.cancel();
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final r = widget.reminder;
    final e = r.event;
    final left = e.start.difference(ref.watch(clockProvider)());
    final started = left <= Duration.zero;
    final minutes = (left.inSeconds / 60).ceil();
    final color = e.urgent ? Palette.urgent : Palette.accent;
    final office = Office.fromHost(e.hostId);
    final speech = ref
        .watch(eventSpeechesProvider((office: office, id: e.id)))
        .firstOrNull;
    final missing =
        speech == null &&
        e.speechWanted &&
        ref.watch(readsSpeechesProvider(office));
    final still = MediaQuery.disableAnimationsOf(context);

    final card = Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Palette.edge),
        boxShadow: Elevation.lifted,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _Ring(left: left, lead: r.lead, color: color),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        started ? l.reminderNow : l.reminderIn(minutes),
                        style: text.labelLarge?.copyWith(
                          fontSize: 14,
                          height: readLine(context),
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Padding(padding: EdgeInsets.only(top: 3)),
                    Seat(
                      upright: 1.5,
                      big: .8,
                      child: NameText(
                        e.title ?? '',
                        maxLines: 2,
                        style: text.headlineSmall?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: headLine(context, 1.3),
                        ),
                      ),
                    ),
                    const Padding(padding: EdgeInsets.only(top: 3)),
                    Text(
                      facts([hmRange(context, e.start, e.end), e.location]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        fontSize: isPhoneWidth(context) ? null : 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(padding: EdgeInsets.only(top: 14)),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.xs,
            children: [
              if (r.category != null)
                CategoryPill(category: r.category)
              else
                EventKindPill(e.meeting ? null : e.kind),
              if (e.urgent) const UrgentPill(),
              if (missing)
                Pill(
                  label: l.speechMissing,
                  icon: AppIcons.fileDashed,
                  color: Palette.urgent,
                ),
            ],
          ),
          const Padding(padding: EdgeInsets.only(top: 14)),
          if (speech != null) ...[
            PillButton(
              label: l.speechRead,
              height: 48,
              icon: const Icon(AppIcons.bookOpenText, size: 18),
              onPressed: () => widget.onRead(speech),
            ),
            const SizedBox(height: Space.s),
          ],
          LayoutBuilder(
            builder: (context, box) => Row(
              children: [
                if (left > const Duration(minutes: 5)) ...[
                  // Half the line, or more when its words ask for it.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: (box.maxWidth - Space.s) / 2,
                      maxWidth: box.maxWidth * .66,
                    ),
                    child: PillButton(
                      label: l.reminderSnooze,
                      kind: PillKind.ghost,
                      height: 48,
                      onPressed: widget.onSnooze,
                    ),
                  ),
                  const SizedBox(width: Space.s),
                ],
                Expanded(
                  child: PillButton(
                    label: l.reminderOk,
                    kind: speech == null ? PillKind.gold : PillKind.outline,
                    height: 48,
                    onPressed: widget.onDone,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: FadeTransition(
        opacity: _enter,
        child: still
            ? card
            : SlideTransition(
                position: Tween(
                  begin: const Offset(0, -.25),
                  end: Offset.zero,
                ).animate(CurvedAnimation(parent: _enter, curve: Motion.out)),
                child: card,
              ),
      ),
    );
  }
}

/// The time left, « 9:42 », in a ring that empties.
class _Ring extends StatelessWidget {
  const _Ring({required this.left, required this.lead, required this.color});
  final Duration left;
  final int lead;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final s = left.isNegative ? 0 : left.inSeconds;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 64,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: 62,
              child: CircularProgressIndicator(
                value: (s / (lead * 60)).clamp(0.0, 1.0),
                strokeWidth: 4,
                strokeAlign: BorderSide.strokeAlignInside,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: Palette.soft(color),
              ),
            ),
            if (s == 0)
              Icon(AppIconsFill.bellRinging, size: 24, color: color)
            else
              Text(
                '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}',
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
