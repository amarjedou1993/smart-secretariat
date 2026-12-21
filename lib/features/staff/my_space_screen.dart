import '../../core/greeting.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../app/staff.dart';
import '../../app/summons.dart';
import '../../core/photo.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../app/admin.dart' show moduleOnProvider;
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../folders/folders_screen.dart' show MyFolders;
import '../meetings/meetings_screen.dart';
import '../reception/reception_ui.dart';
import '../summons/summon_ui.dart';
import 'instructions_screen.dart' show InstructionCard;
import 'staff_ui.dart';

/// "Mon espace": the whole app of a member of staff. Their profile and
/// photo, their availability, the minister's calls, and their audience
/// requests.
class MySpaceScreen extends ConsumerWidget {
  const MySpaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider).value;
    final me = ref.watch(myPersonProvider);
    final now = ref.watch(minuteProvider);
    final greeting = greetingFor(l, now);
    final requests = ref.watch(myAudiencesProvider).value ?? const [];
    final open = requests
        .where(
          (r) =>
              r.isOpen ||
              r.status == AudienceStatus.accepted &&
                  (r.scheduledStart?.isAfter(now) ?? false),
        )
        .toList();
    final past = requests.where((r) => !open.contains(r)).toList();
    final allInstructions = ref.watch(myInstructionsProvider).value ?? const [];
    final instructions = [
      ...allInstructions.where(
        (i) =>
            i.status != InstructionStatus.validated &&
            i.status != InstructionStatus.cancelled,
      ),
      ...allInstructions
          .where((i) => i.status == InstructionStatus.validated)
          .take(3),
    ];

    final hasRequests = ref.watch(moduleOnProvider(AppModule.audiences));
    final hasMeetings = ref.watch(moduleOnProvider(AppModule.meetings));
    return AppShell(
      location: '/',
      title: l.navMySpace,
      subtitle: l.mySpaceSubtitle,
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 900;
          final profile = Reveal(
            child: _ProfileCard(
              me: me,
              fallbackName: user?.displayName ?? '',
              greeting: greeting,
            ),
          );
          final calls = Reveal(index: 2, child: _Calls());
          final requestCta = !hasRequests
              ? const SizedBox.shrink()
              : Reveal(
                  index: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _RequestCta(
                        onTap: me == null
                            ? null
                            : () => showAudienceRequestForm(context, me),
                      ),
                      if (hasMeetings) const SizedBox(height: Space.sm),
                      if (hasMeetings)
                        _MeetingCta(
                          onTap: me == null
                              ? null
                              : () => showMeetingRequestForm(context, me),
                        ),
                    ],
                  ),
                );
          final instructionList = <Widget>[
            if (instructions.isNotEmpty) ...[
              const SizedBox(height: Space.xl),
              SectionHeading(
                label: l.myInstructions,
                count: instructions.where((i) => i.isOpen).length,
              ),
              const SizedBox(height: Space.m),
              ShowMore<Instruction>(
                items: instructions,
                pageSize: 5,
                builder: (context, i, _) => Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: InstructionCard(instruction: i, decider: false),
                ),
              ),
            ],
          ];
          final requestList = <Widget>[
            if (hasRequests) ...[
              const SizedBox(height: Space.xl),
              SectionHeading(
                label: l.myRequests,
                count: requests.isEmpty ? null : requests.length,
              ),
              const SizedBox(height: Space.m),
              if (requests.isEmpty)
                EmptyState(
                  icon: PhosphorIconsBold.handWaving,
                  message: l.noRequests,
                  art: EmptyArt.night,
                ),
              ShowMore<AudienceRequest>(
                items: [...open, ...past],
                pageSize: 5,
                builder: (context, r, _) => Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: AudienceCard(request: r, decider: false),
                ),
              ),
            ],
          ];
          final list = [...instructionList, ...requestList];
          final bottom = pageEndPadding(context);
          if (!wide) {
            // Phones and portrait tablets: three short tabs instead of one
            // long scroll.
            final openInstructions = instructions.where((i) => i.isOpen).length;
            final fresh = instructions.any(
              (i) => i.status == InstructionStatus.sent,
            );
            return _SpaceTabs(
              bottom: bottom,
              // A new instruction opens on « Suivi », where it waits.
              initial: fresh ? (hasRequests ? 2 : 1) : 0,
              tabs: [
                (
                  l.mySpaceTabMe,
                  null,
                  [
                    profile,
                    const SizedBox(height: Space.l),
                    calls,
                    const MyMeetings(),
                  ],
                ),
                if (hasRequests)
                  (
                    l.mySpaceTabRequests,
                    open.isEmpty ? null : open.length,
                    [requestCta, ...requestList],
                  ),
                (
                  l.mySpaceTabFollow,
                  openInstructions == 0 ? null : openInstructions,
                  [
                    if (instructionList.isEmpty)
                      const SizedBox(height: Space.l),
                    ...instructionList,
                    const MyFolders(),
                  ],
                ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 400,
                child: ListView(
                  padding: EdgeInsets.only(bottom: bottom),
                  children: [
                    profile,
                    const SizedBox(height: Space.l),
                    calls,
                    const MyFolders(),
                  ],
                ),
              ),
              const SizedBox(width: Space.xl),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.only(bottom: bottom),
                  children: [requestCta, const MyMeetings(), ...list],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Mon espace on a phone: a segmented bar that stays on top, and the
/// chosen tab's list under it.
class _SpaceTabs extends StatefulWidget {
  const _SpaceTabs({
    required this.tabs,
    required this.bottom,
    this.initial = 0,
  });
  final List<(String, int?, List<Widget>)> tabs;
  final double bottom;
  final int initial;

  @override
  State<_SpaceTabs> createState() => _SpaceTabsState();
}

class _SpaceTabsState extends State<_SpaceTabs> {
  late int _tab = widget.initial;

  @override
  Widget build(BuildContext context) {
    final tab = _tab.clamp(0, widget.tabs.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<int>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: Palette.gold,
            selectedForegroundColor: Palette.night,
            foregroundColor: Palette.text,
            side: BorderSide(color: Palette.cardBorder),
            minimumSize: const Size(0, 48),
          ),
          segments: [
            for (final (i, (label, count, _)) in widget.tabs.indexed)
              ButtonSegment(
                value: i,
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    count == null ? label : '$label · $count',
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
          ],
          selected: {tab},
          onSelectionChanged: (v) {
            HapticFeedback.selectionClick();
            setState(() => _tab = v.first);
          },
        ),
        const SizedBox(height: Space.m),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: ListView(
              key: ValueKey(tab),
              padding: EdgeInsets.only(bottom: widget.bottom),
              children: widget.tabs[tab].$3,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard({
    required this.me,
    required this.fallbackName,
    required this.greeting,
  });
  final Person? me;
  final String fallbackName;
  final String greeting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final pending = ref.watch(myPhotoRequestProvider).value;
    final presence = me == null
        ? null
        : ref.watch(presenceProvider).value?[me!.id];
    final service = ref.read(staffServiceProvider);
    final name = me?.fullName ?? fallbackName;

    Future<void> changePhoto() async {
      try {
        final uri = await pickPortrait();
        if (uri == null || me == null) return;
        await service.submitPhoto(me!, uri);
        if (context.mounted) {
          toast(context, l.photoSent, icon: PhosphorIconsBold.camera);
        }
      } on FormatException {
        if (context.mounted) {
          toast(context, l.photoError, icon: PhosphorIconsBold.warningCircle);
        }
      }
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Palette.gold.withValues(alpha: .28)),
        boxShadow: Elevation.lifted,
        color: Palette.surfaceLow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 300,
            child: PersonPortrait(
              name: name,
              initials: me?.initials ?? '?',
              photo: photoProvider(pending?.photo ?? me?.photoUrl),
              radius: 0,
              initialsAlignment: const Alignment(0, -.4),
              child: Stack(
                children: [
                  PositionedDirectional(
                    top: Space.m,
                    end: Space.m,
                    child: _GlassButton(
                      icon: PhosphorIconsBold.camera,
                      label: l.changePhoto,
                      onTap: me == null ? null : changePhoto,
                    ),
                  ),
                  if (pending != null)
                    PositionedDirectional(
                      top: Space.m,
                      start: Space.m,
                      child: Pill(
                        label: l.photoPendingShort,
                        icon: PhosphorIconsBold.hourglassMedium,
                        color: Palette.goldLight,
                        filled: true,
                      ),
                    ),
                  PositionedDirectional(
                    start: Space.l,
                    end: Space.l,
                    bottom: Space.l,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greeting,
                          style: text.labelSmall?.copyWith(
                            color: Palette.goldLight,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          name,
                          style: text.headlineMedium?.copyWith(
                            shadows: [
                              Shadow(
                                color: Colors.black.withValues(alpha: 0.6),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                        ),
                        if (me != null)
                          Text(
                            ar ? me!.titleAr : me!.titleFr,
                            style: text.bodyLarge?.copyWith(
                              color: Palette.goldLight,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (pending != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.l,
                vertical: 10,
              ),
              color: Palette.gold.withValues(alpha: .12),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsBold.hourglassMedium,
                    size: 18,
                    color: Palette.gold,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l.photoPending,
                      style: text.bodySmall?.copyWith(color: Palette.text),
                    ),
                  ),
                  TextButton(
                    onPressed: () => service.withdrawPhoto(pending.personId),
                    child: Text(
                      l.withdraw,
                      style: TextStyle(color: Palette.gold),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.myStatus, style: text.labelSmall),
                const SizedBox(height: Space.s),
                Row(
                  children: [
                    for (final p in Presence.values) ...[
                      if (p != Presence.office) const SizedBox(width: Space.s),
                      Expanded(
                        child: _PresenceOption(
                          presence: p,
                          selected: presence == p,
                          onTap: me == null
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  service.setPresence(p);
                                },
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PresenceOption extends StatelessWidget {
  const _PresenceOption({
    required this.presence,
    required this.selected,
    required this.onTap,
  });
  final Presence presence;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = presenceColor(presence);
    return Pressable(
      radius: 18,
      onTap: onTap,
      semanticLabel: presenceName(l, presence),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 76,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? c.withValues(alpha: .2) : Palette.surface,
          border: Border.all(
            color: selected ? c : Palette.stroke,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: c.withValues(alpha: .25),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              presenceIcon(presence),
              color: selected ? c : Palette.muted,
              size: 22,
            ),
            const SizedBox(height: 8),
            Text(
              presenceName(l, presence),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Palette.text : Palette.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: 99,
    onTap: onTap,
    semanticLabel: label,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Palette.text.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(99),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.33),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: Palette.night),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Palette.night,
            ),
          ),
        ],
      ),
    ),
  );
}

class _RequestCta extends StatelessWidget {
  const _RequestCta({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: l.requestAudience,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [Palette.gold, Palette.gold, Palette.gold],
          ),
          boxShadow: [
            BoxShadow(
              color: Palette.gold.withValues(alpha: .3),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -10,
              bottom: -26,
              child: Icon(
                PhosphorIconsFill.handWaving,
                size: 130,
                color: Palette.night.withValues(alpha: .08),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Space.l),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Palette.night.withValues(alpha: .9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      PhosphorIconsFill.handWaving,
                      color: Palette.gold,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.requestAudience,
                          style: text.titleLarge?.copyWith(
                            color: Palette.night,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          l.requestAudienceBody,
                          style: text.bodySmall?.copyWith(
                            color: Palette.night.withValues(alpha: .75),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: Space.m),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? PhosphorIconsBold.arrowLeft
                        : PhosphorIconsBold.arrowRight,
                    color: Palette.night,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's calls for this person. The full-screen alert itself comes from
/// LiveAlerts; this list keeps the latest ones in view.
class _Calls extends ConsumerWidget {
  const _Calls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final personId = ref.watch(
      currentUserProvider.select((u) => u.value?.personId),
    );
    final calls = [
      for (final s in ref.watch(todaySummonsProvider).value ?? <Summon>[])
        if (s.toPersonId == personId) s,
    ];
    return GlassCard(
      padding: EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(PhosphorIconsBold.megaphoneSimple, size: 40),
              const SizedBox(width: Space.m),
              Expanded(child: Text(l.myCalls, style: text.titleLarge)),
            ],
          ),
          SizedBox(height: Space.m),
          if (calls.isEmpty)
            Text(
              l.noCallsToday,
              style: text.bodyMedium?.copyWith(color: Palette.muted),
            )
          else
            for (final s in calls.take(4))
              Padding(
                padding: EdgeInsets.only(bottom: Space.s),
                child: Row(
                  children: [
                    Icon(
                      summonStatusIcon(s.status),
                      size: 18,
                      color: summonStatusColor(s.status),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${hm(context, s.createdAt)} · ${officeName(l, s.fromName)}',
                        style: text.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      summonStatusName(l, s),
                      style: text.bodySmall?.copyWith(
                        color: summonStatusColor(s.status),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Second way in, quieter than the gold audience card: ask for a meeting,
/// with a body under supervision or colleagues.
class _MeetingCta extends StatelessWidget {
  const _MeetingCta({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: l.requestMeeting,
      child: GlassCard(
        padding: EdgeInsets.all(Space.card),
        child: Row(
          children: [
            IconBadge(PhosphorIconsBold.usersFour, size: 52),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.requestMeeting, style: text.titleLarge),
                  const SizedBox(height: Space.xs),
                  Text(l.requestMeetingHint, style: text.bodySmall),
                ],
              ),
            ),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? PhosphorIconsBold.arrowLeft
                  : PhosphorIconsBold.arrowRight,
              color: Palette.gold,
            ),
          ],
        ),
      ),
    );
  }
}
