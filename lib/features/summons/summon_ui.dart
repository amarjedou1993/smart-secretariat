import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/providers.dart';
import '../../app/summons.dart';
import '../../core/photo.dart';
import '../../app/staff.dart' show presenceProvider;
import '../staff/staff_ui.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import '../../core/widgets/modal.dart';

Color urgencyColor(SummonUrgency u) => switch (u) {
  SummonUrgency.normal => const Color(0xFF93BFA8),
  SummonUrgency.urgent => const Color(0xFFE3A774),
  SummonUrgency.immediate => Palette.alert,
};

String urgencyName(AppLocalizations l, SummonUrgency u) => switch (u) {
  SummonUrgency.normal => l.urgencyNormal,
  SummonUrgency.urgent => l.urgencyUrgent,
  SummonUrgency.immediate => l.urgencyImmediate,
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
  SummonStatus.coming || SummonStatus.arrived => Palette.gold,
  SummonStatus.delayed => const Color(0xFFE3A774),
  SummonStatus.unavailable => Palette.alert,
  SummonStatus.cancelled => Palette.muted,
};

IconData summonStatusIcon(SummonStatus s) => switch (s) {
  SummonStatus.sent => PhosphorIconsLight.clockCountdown,
  SummonStatus.coming => PhosphorIconsLight.personSimpleWalk,
  SummonStatus.delayed => PhosphorIconsLight.hourglassMedium,
  SummonStatus.unavailable => PhosphorIconsLight.prohibit,
  SummonStatus.arrived => PhosphorIconsLight.userCheck,
  SummonStatus.cancelled => PhosphorIconsLight.arrowCounterClockwise,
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
      icon: const Icon(PhosphorIconsLight.megaphoneSimple, size: 20),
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
    toast(context, l.summonSent, icon: PhosphorIconsLight.megaphoneSimple);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final p = widget.person;
    final ar = isArabic(context);
    return FormDialog(
      title: l.summon,
      icon: PhosphorIconsLight.megaphoneSimple,
      maxWidth: 520,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          height: 46,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        PillButton(
          label: l.sendSummon,
          height: 46,
          icon: const Icon(PhosphorIconsLight.paperPlaneTilt, size: 18),
          onPressed: _sending ? null : _send,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GoldAvatar(
                initials: p.initials,
                size: 64,
                photo: photoProvider(p.photoUrl),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isolate(p.fullName), style: text.titleLarge),
                    Text(
                      ar ? p.titleAr : p.titleFr,
                      style: text.bodyMedium?.copyWith(color: Palette.gold),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Builder(
            builder: (context) {
              final presence = ref.watch(presenceProvider).value?[p.id];
              if (presence == null) return const SizedBox.shrink();
              final warn = presence != Presence.office;
              return Padding(
                padding: const EdgeInsets.only(top: Space.m),
                child: warn
                    ? Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: presenceColor(presence).withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              presenceIcon(presence),
                              size: 18,
                              color: presenceColor(presence),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                presence == Presence.away
                                    ? l.currentlyAway(p.fullName)
                                    : l.currentlyInMeeting(p.fullName),
                                style: text.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: PresencePill(presence),
                      ),
              );
            },
          ),
          const SizedBox(height: Space.l),
          Text(l.urgencyLabel, style: text.labelMedium),
          const SizedBox(height: Space.s),
          Row(
            children: [
              for (final u in SummonUrgency.values) ...[
                if (u != SummonUrgency.normal) const SizedBox(width: Space.s),
                Expanded(
                  child: _UrgencyTile(
                    urgency: u,
                    selected: u == _urgency,
                    onTap: () => setState(() => _urgency = u),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.l),
          TextField(
            controller: _note,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(labelText: l.summonNote),
          ),
        ],
      ),
    );
  }
}

class _UrgencyTile extends StatelessWidget {
  const _UrgencyTile({
    required this.urgency,
    required this.selected,
    required this.onTap,
  });
  final SummonUrgency urgency;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = urgencyColor(urgency);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? c.withValues(alpha: .16) : Palette.surface,
            border: Border.all(
              color: selected ? c : Palette.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                switch (urgency) {
                  SummonUrgency.normal => PhosphorIconsLight.bell,
                  SummonUrgency.urgent => PhosphorIconsLight.bellRinging,
                  SummonUrgency.immediate => PhosphorIconsLight.warningCircle,
                },
                color: c,
                size: 22,
              ),
              const SizedBox(height: 4),
              Text(
                urgencyName(l, urgency),
                style: TextStyle(
                  color: selected ? c : Palette.text,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
