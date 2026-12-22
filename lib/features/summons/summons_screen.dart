import '../../core/office_text.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../app/summons.dart';
import '../../core/photo.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../directory/directory_screen.dart' show PersonTap;
import '../reception/alerts.dart' show AlertStage;
import '../reception/reception_ui.dart';
import 'summon_ui.dart';

final _peopleByIdProvider = StreamProvider<Map<String, Person>>(
  (ref) => ref
      .watch(directoryRepositoryProvider)
      .watchPeople()
      .map((list) => {for (final p in list) p.id: p}),
);

/// Who has been called to the minister's office today, and their answers,
/// live.
class SummonsScreen extends ConsumerWidget {
  const SummonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final all = ref.watch(officeSummonsProvider).value ?? const <Summon>[];
    final open = all.where((s) => s.isOpen).toList();
    final past = all.where((s) => !s.isOpen).toList();

    return AppShell(
      location: '/summons',
      title: l.summonsTitle,
      subtitle: l.summonsSubtitle(headOf(l, ref.watch(officeProvider))),
      actions: [
        PillButton(
          label: l.summon,
          icon: const Icon(PhosphorIconsBold.megaphoneSimple, size: 20),
          height: 44,
          onPressed: () => context.go('/directory'),
        ),
      ],
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          BoxSection(
            rows: true,
            heading: SectionHeading(
              label: l.openSummons,
              count: open.length,
              tone: BoxTone.progress,
              icon: PhosphorIconsFill.megaphoneSimple,
            ),
            child: open.isEmpty
                ? EmptyState(
                    icon: PhosphorIconsBold.megaphoneSimple,
                    message: '${l.noSummons}\n${l.summonFromDirectory}',
                    art: EmptyArt.night,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < open.length; i++)
                        GroupedItem(
                          index: i,
                          gapAbove: true,
                          child: Reveal(
                            key: ValueKey(open[i].id),
                            index: i,
                            child: SummonCard(summon: open[i]),
                          ),
                        ),
                    ],
                  ),
          ),
          if (past.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            BoxSection(
              rows: true,
              heading: SectionHeading(
                label: l.pastSummons,
                count: past.length,
                tone: BoxTone.past,
                icon: PhosphorIconsFill.clock,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, s) in past.indexed)
                    GroupedItem(
                      index: i,
                      gap: Space.s,
                      gapAbove: true,
                      child: SummonCard(summon: s, compact: true),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SummonCard extends ConsumerWidget {
  const SummonCard({super.key, required this.summon, this.compact = false});
  final Summon summon;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final s = summon;
    final person = ref.watch(_peopleByIdProvider).value?[s.toPersonId];
    final now = ref.watch(minuteProvider);
    final status = summonStatusColor(s.status);
    final urgency = urgencyColor(s.urgency);
    final service = ref.read(summonServiceProvider);
    final ar = isArabic(context);

    final statusPill = Pill(
      label: summonStatusName(l, s),
      icon: summonStatusIcon(s.status),
      color: status,
      filled: s.status != SummonStatus.sent,
    );

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Palette.line),
          color: Palette.surface,
        ),
        child: Row(
          children: [
            PersonTap(
              person: person,
              child: GoldAvatar(
                initials: person?.initials ?? '?',
                size: 36,
                photo: photoProvider(person?.photoUrl),
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(child: NameText(s.toName, style: text.bodyLarge)),
            Text(hm(context, s.createdAt), style: text.bodySmall),
            const SizedBox(width: Space.m),
            statusPill,
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Palette.border),
        color: Palette.card,
        boxShadow: Elevation.card,
      ),
      padding: const EdgeInsets.all(Space.m),
      child: LayoutBuilder(
        builder: (context, box) {
          final narrow = box.maxWidth < 620;
          final who = Row(
            children: [
              PersonTap(
                person: person,
                child: GoldAvatar(
                  initials: person?.initials ?? '?',
                  size: 64,
                  photo: photoProvider(person?.photoUrl),
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isolate(s.toName),
                      style: text.headlineSmall?.copyWith(fontSize: 21),
                    ),
                    if (person != null)
                      Text(
                        ar ? person.titleAr : person.titleFr,
                        style: text.bodyMedium?.copyWith(color: Palette.muted),
                      ),
                    const SizedBox(height: Space.s),
                    Wrap(
                      spacing: Space.s,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Pill(label: urgencyName(l, s.urgency), color: urgency),
                        statusPill,
                        Text(
                          '${l.sentAt(hm(context, s.createdAt))} · ${duration(l, now.difference(s.createdAt))}',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                    if (s.note != null) ...[
                      const SizedBox(height: Space.s),
                      Text(
                        '« ${s.note} »',
                        style: text.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
          final actions = Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              PillButton(
                label: l.markArrived,
                height: 42,
                icon: const Icon(PhosphorIconsBold.userCheck, size: 18),
                onPressed: () => service.arrived(s),
              ),
              PillButton(
                label: l.withdrawSummon,
                kind: PillKind.ghost,
                height: 42,
                onPressed: () => service.withdraw(s),
              ),
            ],
          );
          return narrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    who,
                    const SizedBox(height: Space.m),
                    actions,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: who),
                    const SizedBox(width: Space.m),
                    actions,
                  ],
                );
        },
      ),
    );
  }
}

/// Full-screen summons on the tablet of the person called in.
class SummonAlert extends ConsumerWidget {
  const SummonAlert({super.key, required this.summon, required this.onDone});
  final Summon summon;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final service = ref.read(summonServiceProvider);
    final color = urgencyColor(summon.urgency);
    Future<void> reply(SummonStatus st, {int? eta}) async {
      await service.reply(summon, st, etaMinutes: eta);
      onDone();
    }

    return AlertStage(
      color: color,
      icon: PhosphorIconsBold.megaphoneSimple,
      kicker:
          '${l.summonAlertTitle(headOfHost(l, summon.hostId))} · '
          '${urgencyName(l, summon.urgency)}',
      title: l.summonAlertBody(headOfHost(l, summon.hostId)),
      subtitle: summon.fromName.isEmpty
          ? null
          : l.summonFrom(officeName(l, summon.fromName)),
      body: [
        l.sentAt(hm(context, summon.createdAt)),
        if (summon.note != null) '« ${summon.note} »',
      ].join('\n'),
      titleStyle: text.headlineMedium,
      actions: [
        PillButton(
          label: l.replyComing,
          height: 56,
          icon: const Icon(PhosphorIconsBold.personSimpleWalk),
          onPressed: () => reply(SummonStatus.coming),
        ),
        PillButton(
          label: l.replyDelayed,
          kind: PillKind.outline,
          height: 56,
          onPressed: () => reply(SummonStatus.delayed, eta: 10),
        ),
        PillButton(
          label: l.replyUnavailable,
          kind: PillKind.ghost,
          height: 56,
          onPressed: () => reply(SummonStatus.unavailable),
        ),
      ],
    );
  }
}
