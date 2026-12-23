import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_icons.dart';

import '../../app/providers.dart';
import '../../app/summons.dart';
import '../../core/photo.dart';
import '../../app/staff.dart' show presenceProvider;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../staff/staff_ui.dart' show PresenceDot;
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import '../../core/widgets/modal.dart';

Color urgencyColor(SummonUrgency u) => switch (u) {
  SummonUrgency.normal => Palette.muted,
  SummonUrgency.urgent => Palette.accent,
  SummonUrgency.immediate => Palette.alert,
};

String urgencyName(AppLocalizations l, SummonUrgency u) => switch (u) {
  SummonUrgency.normal => l.urgencyNormal,
  SummonUrgency.urgent => l.urgencyUrgent,
  SummonUrgency.immediate => l.urgencyImmediate,
};

IconData urgencyIcon(SummonUrgency u) => switch (u) {
  SummonUrgency.normal => AppIcons.bell,
  SummonUrgency.urgent => AppIcons.bellRinging,
  SummonUrgency.immediate => AppIcons.warningCircle,
};

String summonStatusName(AppLocalizations l, Summon s) => switch (s.status) {
  SummonStatus.sent => l.summonStatusSent,
  SummonStatus.coming => l.summonStatusComing,
  SummonStatus.delayed => l.summonStatusDelayed(s.etaMinutes ?? 10),
  SummonStatus.unavailable => l.summonStatusUnavailable,
  SummonStatus.arrived => l.summonStatusArrived,
  SummonStatus.cancelled => l.summonStatusCancelled,
};

Color summonStatusColor(SummonStatus s) => switch (s) {
  SummonStatus.sent => Palette.muted,
  SummonStatus.coming || SummonStatus.arrived => Palette.ok,
  SummonStatus.delayed => Palette.accent,
  SummonStatus.unavailable => Palette.alert,
  SummonStatus.cancelled => Palette.muted,
};

IconData summonStatusIcon(SummonStatus s) => switch (s) {
  SummonStatus.sent => AppIcons.clockCountdown,
  SummonStatus.coming => AppIcons.personSimpleWalk,
  SummonStatus.delayed => AppIcons.hourglassMedium,
  SummonStatus.unavailable => AppIcons.prohibit,
  SummonStatus.arrived => AppIcons.userCheck,
  SummonStatus.cancelled => AppIcons.arrowCounterClockwise,
};

/// "Convoquer" button for the person card, shown to those who may summon.
class SummonButton extends ConsumerWidget {
  const SummonButton({super.key, required this.person});
  final Person person;

  /// Whether the signed-in account may summon [person].
  static bool shows(WidgetRef ref, Person person) {
    final user = ref.watch(currentUserProvider).value;
    return (user?.role.canSummon ?? false) &&
        person.canBeSummoned &&
        user?.personId != person.id;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!shows(ref, person)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return PillButton(
      label: l.summon,
      icon: const Icon(AppIcons.megaphoneSimple, size: 20),
      expand: true,
      onPressed: () async {
        final sent = await showSummonDialog(context, person);
        if (sent && context.mounted) Navigator.of(context).maybePop();
      },
    );
  }
}

/// Choose urgency and an optional message, then send. True when sent.
Future<bool> showSummonDialog(BuildContext context, Person person) async =>
    await showAppDialog<bool>(
      context: context,
      builder: (_) => _SummonDialog(person: person),
    ) ??
    false;

class _SummonDialog extends ConsumerStatefulWidget {
  const _SummonDialog({required this.person});
  final Person person;

  @override
  ConsumerState<_SummonDialog> createState() => _SummonDialogState();
}

class _SummonDialogState extends ConsumerState<_SummonDialog> {
  SummonUrgency _urgency = SummonUrgency.normal;
  final _note = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    HapticFeedback.mediumImpact();
    await ref
        .read(summonServiceProvider)
        .send(widget.person, urgency: _urgency, note: _note.text);
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    Navigator.of(context).pop(true);
    toast(context, l.summonSent, icon: AppIcons.megaphoneSimple);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final p = widget.person;
    final ar = isArabic(context);
    return FormDialog(
      title: l.summon,
      icon: AppIcons.megaphoneSimple,
      maxWidth: 460,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          height: 46,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        PillButton(
          label: l.send,
          height: 46,
          icon: const Icon(AppIcons.paperPlaneTilt, size: 18),
          busy: _sending,
          onPressed: _sending ? null : _send,
        ),
      ],
      child: FormStack(
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  GoldAvatar(
                    initials: p.initials,
                    size: 44,
                    photo: photoProvider(p.photoUrl),
                  ),
                  if (ref.watch(presenceProvider).value?[p.id] case final at?)
                    PositionedDirectional(
                      end: -1,
                      bottom: -1,
                      child: PresenceDot(at),
                    ),
                ],
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isolate(p.fullName),
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(ar ? p.titleAr : p.titleFr, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          Builder(
            builder: (context) {
              final presence = ref.watch(presenceProvider).value?[p.id];
              final away = presence == Presence.away;
              if (!away && presence != Presence.meeting) {
                return const SizedBox.shrink();
              }
              final tone = away ? Palette.urgent : Palette.accent;
              return Container(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    tone.withValues(alpha: .1),
                    Palette.card,
                  ),
                  borderRadius: BorderRadius.circular(Radii.inner),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(AppIcons.warning, size: 18, color: tone),
                    ),
                    const Padding(padding: EdgeInsets.only(left: 9)),
                    Expanded(
                      child: Text(
                        away
                            ? l.currentlyAway(p.fullName)
                            : l.currentlyInMeeting(p.fullName),
                        style: text.bodyMedium,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Segmented<SummonUrgency>(
            value: _urgency,
            onChanged: (u) => setState(() => _urgency = u),
            segments: [
              for (final u in SummonUrgency.values)
                Segment(u, urgencyName(l, u)),
            ],
          ),
          TextField(
            controller: _note,
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(
              alignLabelWithHint: true,
              label: FieldLabel(l.summonNote, area: true),
            ),
          ),
        ],
      ),
    );
  }
}
