import '../../app/cleared.dart';
import '../../core/widgets/swipe.dart';
import '../../core/office_text.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_icons.dart';

import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../app/summons.dart';
import '../../app/staff.dart' show presenceProvider;
import '../../core/photo.dart';
import '../staff/staff_ui.dart' show PresenceDot;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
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
    final past = ref
        .watch(clearedProvider)
        .keep(all.where((s) => !s.isOpen), Clearable.summon);

    return AppShell(
      location: '/summons',
      title: l.summonsTitle,
      subtitle: l.summonsSubtitle(headOf(l, ref.watch(officeProvider))),
      actions: [
        PillButton(
          label: l.summon,
          icon: const Icon(AppIcons.megaphoneSimple, size: 20),
          height: 48,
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
              icon: AppIconsFill.megaphoneSimple,
            ),
            child: open.isEmpty
                ? Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: isPhoneWidth(context) ? 8 : 12,
                    ),
                    child: EmptyState(
                      bare: true,
                      icon: AppIcons.megaphoneSimple,
                      message: '${l.noSummons}\n${l.summonFromDirectory}',
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < open.length; i++)
                        GroupedItem(
                          index: i,
                          gapAbove: true,
                          child: SummonCard(
                            key: ValueKey(open[i].id),
                            summon: open[i],
                          ),
                        ),
                    ],
                  ),
          ),
          if (past.isNotEmpty) ...[
            SizedBox(height: sectionGap(context, 21)),
            BoxSection(
              rows: true,
              heading: SectionHeading(
                label: l.pastSummons,
                count: past.length,
                tone: BoxTone.past,
                icon: AppIconsFill.clock,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, s) in past.indexed)
                    GroupedItem(
                      index: i,
                      gap: Space.s,
                      gapAbove: true,
                      child: SwipeRow(
                        clear: Clearable.summon(s),
                        child: SummonCard(summon: s, compact: true),
                      ),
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
      filled: true,
    );
    Widget portrait(double size) => s.toDesk
        ? Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Palette.innerHigh,
            ),
            child: Icon(AppIcons.desk, size: size * .45, color: Palette.text),
          )
        : Bleed(
            // The finger area runs past a small portrait.
            vertical: size < 48 ? (48 - size) / 2 : 0,
            start: size < 48 ? (48 - size) / 2 : 0,
            end: size < 48 ? (48 - size) / 2 : 0,
            child: PersonTap(
              person: person,
              child: GoldAvatar(
                initials: person?.initials ?? '?',
                size: size,
                photo: photoProvider(person?.photoUrl),
              ),
            ),
          );

    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 13),
        child: Row(
          children: [
            portrait(38),
            const Padding(padding: EdgeInsets.only(left: 14)),
            Expanded(
              child: NameText(
                s.toName,
                style: text.titleMedium?.copyWith(fontSize: 15),
              ),
            ),
            const Padding(padding: EdgeInsets.only(left: 14)),
            Text(
              hm(context, s.createdAt),
              style: text.bodySmall?.copyWith(
                fontSize: 15,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const Padding(padding: EdgeInsets.only(left: 14)),
            statusPill,
          ],
        ),
      );
    }

    final presence = ref.watch(presenceProvider).value?[s.toPersonId];
    return Padding(
      padding: isPhoneWidth(context)
          ? const EdgeInsets.fromLTRB(15, 13.2, 15, 14)
          : const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      child: LayoutBuilder(
        builder: (context, box) {
          final narrow = box.maxWidth < 620;
          final who = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  portrait(56),
                  if (presence != null && !s.toDesk)
                    PositionedDirectional(
                      end: -1,
                      bottom: -1,
                      child: PresenceDot(presence),
                    ),
                ],
              ),
              Padding(
                padding: EdgeInsetsDirectional.only(
                  end: isPhoneWidth(context) ? 12 : 17,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isolate(s.toName),
                      style: titleTracking(
                        context,
                        text.titleMedium?.copyWith(
                          fontSize: isPhoneWidth(context) ? 17 : 18,
                          fontWeight: Weights.name,
                          height: headLine(context, 1.2),
                        ),
                        -.02,
                      ),
                    ),
                    if (person != null) ...[
                      Padding(
                        padding: EdgeInsets.only(
                          top: isPhoneWidth(context) ? 3.8 : 3,
                        ),
                      ),
                      Text(
                        ar ? person.titleAr : person.titleFr,
                        style: text.bodySmall,
                      ),
                    ],
                    const Padding(padding: EdgeInsets.only(top: 6)),
                    Wrap(
                      spacing: Space.s,
                      runSpacing: Space.xs,
                      children: [
                        Pill(
                          label: urgencyName(l, s.urgency),
                          icon: urgencyIcon(s.urgency),
                          color: urgency,
                          filled: true,
                        ),
                        statusPill,
                      ],
                    ),
                    const Padding(padding: EdgeInsets.only(top: 6)),
                    Text(
                      '${l.sentAt(hm(context, s.createdAt))} · ${duration(l, now.difference(s.createdAt))}',
                      style: text.bodySmall?.copyWith(fontSize: 14),
                    ),
                    if (s.note != null) ...[
                      const Padding(padding: EdgeInsets.only(top: 6)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Palette.inner,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isolate(s.note!),
                          style: text.bodyMedium?.copyWith(fontSize: 15),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
          final arrived = PillButton(
            label: l.markArrived,
            expand: true,
            height: 48,
            icon: const Icon(AppIcons.check, size: 18),
            onPressed: () => service.arrived(s),
          );
          final withdraw = PillButton(
            label: l.withdrawSummon,
            kind: PillKind.ghost,
            onPressed: () => service.withdraw(s),
          );
          return narrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    who,
                    const SizedBox(height: Space.sm),
                    Row(
                      children: [
                        Expanded(child: arrived),
                        const Padding(padding: EdgeInsets.only(left: 6)),
                        withdraw,
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: who),
                    const SizedBox(width: Space.m),
                    SizedBox(
                      width: MediaQuery.textScalerOf(context)
                          .scale(isRoomyScreen(context) ? 166 : 174)
                          .clamp(174, 260),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          arrived,
                          const Padding(padding: EdgeInsets.only(top: 6)),
                          withdraw,
                        ],
                      ),
                    ),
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
    final service = ref.read(summonServiceProvider);
    final color = urgencyColor(summon.urgency);
    Future<void> reply(SummonStatus st, {int? eta}) async {
      await service.reply(summon, st, etaMinutes: eta);
      onDone();
    }

    return AlertStage(
      color: color,
      icon: AppIcons.megaphoneSimple,
      kicker:
          '${l.summonAlertTitle(headOfHost(l, summon.hostId))} · '
          '${urgencyName(l, summon.urgency)}',
      title: l.summonAlertBody(headOfHost(l, summon.hostId)),
      subtitle: facts([
        if (summon.fromName.isNotEmpty)
          l.summonFrom(officeName(l, summon.fromName)),
        l.sentAt(hm(context, summon.createdAt)),
      ]),
      facts: [?summon.note],
      actions: [
        PillButton(
          label: l.replyComing,
          height: 56,
          icon: const Icon(AppIcons.personSimpleWalk),
          onPressed: () => reply(SummonStatus.coming),
        ),
        PillButton(
          label: l.replyDelayed,
          kind: PillKind.ghost,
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
