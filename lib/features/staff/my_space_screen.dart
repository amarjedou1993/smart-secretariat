import 'dart:math' as math;

import '../../app/cleared.dart';
import '../../core/widgets/swipe.dart';
import '../../core/greeting.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../app/staff.dart';
import '../../app/summons.dart';
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/modal.dart' show isPhoneWidth;
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/segmented.dart';
import '../../core/widgets/modal.dart' show isRoomyScreen;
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
    final cleared = ref.watch(clearedProvider);
    final past = cleared.keep(
      requests.where((r) => !open.contains(r)),
      Clearable.answer,
    );
    final allInstructions = ref.watch(myInstructionsProvider).value ?? const [];
    final instructions = [
      ...allInstructions.where(
        (i) =>
            i.status != InstructionStatus.validated &&
            i.status != InstructionStatus.cancelled,
      ),
      ...cleared
          .keep(
            allInstructions.where(
              (i) => i.status == InstructionStatus.validated,
            ),
            Clearable.task,
          )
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
          final wide =
              box.maxWidth >= 720 && MediaQuery.sizeOf(context).width >= 1000;
          final profile = _ProfileCard(
            me: me,
            fallbackName: user?.displayName ?? '',
            initials: user?.initials ?? '',
            greeting: greeting,
          );
          final calls = _Calls();
          final requestCta = !hasRequests
              ? const SizedBox.shrink()
              : Column(
                  children: [
                    _Ask(
                      main: true,
                      icon: AppIcons.handWaving,
                      title: l.requestAudience,
                      body: l.requestAudienceBody,
                      onTap: me == null
                          ? null
                          : () => showAudienceRequestForm(context, me),
                    ),
                    if (hasMeetings) ...[
                      Padding(
                        padding: EdgeInsets.only(
                          top: isPhoneWidth(context) ? 12 : 20,
                        ),
                      ),
                      _Ask(
                        icon: AppIcons.usersFour,
                        title: l.requestMeeting,
                        body: l.requestMeetingHint,
                        onTap: me == null
                            ? null
                            : () => showMeetingRequestForm(context, me),
                      ),
                    ],
                  ],
                );
          final instructionList = <Widget>[
            if (instructions.isNotEmpty) ...[
              SizedBox(height: wide ? Space.card : Space.xl),
              HeadingLine(
                SectionHeading(
                  tone: BoxTone.instructions,
                  icon: AppIconsFill.clipboardText,
                  label: l.myInstructions,
                  count: instructions.where((i) => i.isOpen).length,
                ),
              ),
              ShowMore<Instruction>(
                items: instructions,
                pageSize: 5,
                box: true,
                builder: (context, i, _) => SwipeRow(
                  clear: i.status == InstructionStatus.validated
                      ? Clearable.task(i)
                      : null,
                  child: InstructionCard(instruction: i, decider: false),
                ),
              ),
            ],
          ];
          final requestList = <Widget>[
            if (hasRequests) ...[
              Padding(
                padding: EdgeInsets.only(
                  top: wide
                      ? 20
                      : isPhoneWidth(context)
                      ? 14
                      : 40,
                ),
              ),
              HeadingLine(
                SectionHeading(
                  tone: BoxTone.people,
                  icon: AppIconsFill.handWaving,
                  label: l.myRequests,
                  count: open.isEmpty && past.isEmpty
                      ? null
                      : open.length + past.length,
                ),
              ),
              if (open.isEmpty && past.isEmpty)
                EmptyState(icon: AppIcons.handWaving, message: l.noRequests),
              ShowMore<AudienceRequest>(
                items: [...open, ...past],
                pageSize: 5,
                box: true,
                builder: (context, r, _) => SwipeRow(
                  clear: open.contains(r) ? null : Clearable.answer(r),
                  child: MyRequestCard(request: r),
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
                    Padding(
                      padding: EdgeInsets.only(
                        top: isPhoneWidth(context) ? 14 : 20,
                      ),
                    ),
                    calls,
                    const MyMeetings(),
                  ],
                ),
                if (hasRequests)
                  (l.mySpaceTabRequests, null, [requestCta, ...requestList]),
                (
                  l.mySpaceTabFollow,
                  openInstructions == 0 ? null : openInstructions,
                  [
                    if (instructionList.isEmpty)
                      const SizedBox(height: Space.l),
                    // The tabs above bring the air of the first heading.
                    ...instructionList.skip(1),
                    Padding(
                      padding: EdgeInsets.only(
                        top: isPhoneWidth(context) ? 13 : 20,
                      ),
                    ),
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
                width: math.min(400, box.maxWidth * .5),
                child: PageListView(
                  padding: EdgeInsets.only(bottom: bottom),
                  children: [
                    profile,
                    const SizedBox(height: Space.card),
                    calls,
                    const Padding(padding: EdgeInsets.only(top: 20)),
                    const MyFolders(),
                  ],
                ),
              ),
              const SizedBox(width: Space.card),
              Expanded(
                child: PageListView(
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
  /// Chosen by a tap; until then, where something waits.
  int? _tab;

  @override
  Widget build(BuildContext context) {
    final tab = (_tab ?? widget.initial).clamp(0, widget.tabs.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Segmented<int>(
          segments: [
            for (final (i, (label, count, _)) in widget.tabs.indexed)
              Segment(i, count == null ? label : '$label · $count'),
          ],
          value: tab,
          onChanged: (v) => setState(() => _tab = v),
        ),
        Padding(padding: EdgeInsets.only(top: isPhoneWidth(context) ? 14 : 20)),
        Expanded(
          child: UnderBar(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: PageListView(
                key: ValueKey(tab),
                padding: EdgeInsets.only(bottom: widget.bottom),
                children: widget.tabs[tab].$3,
              ),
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
    required this.initials,
    required this.greeting,
  });
  final Person? me;
  final String fallbackName;

  /// Of the account, until it has a card in the directory.
  final String initials;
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
          toast(context, l.photoSent, icon: AppIcons.camera);
        }
      } on FormatException {
        if (context.mounted) {
          toast(context, l.photoError, icon: AppIcons.warningCircle);
        }
      }
    }

    // Mockup « Mon espace »: a compact header (portrait, greeting, name,
    // function in amber) instead of a 300 px photo, then the availability
    // in a soft inner box, all in one white box.
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: isPhoneWidth(context)
                ? const EdgeInsets.fromLTRB(19, 19, 19, 16)
                : const EdgeInsets.fromLTRB(23, 23, 23, 16),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: l.changePhoto,
                  child: InkWell(
                    onTap: me == null ? null : changePhoto,
                    customBorder: const CircleBorder(),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        GoldAvatar(
                          initials: me?.initials ?? initials,
                          size: 84,
                          letters: 24,
                          photo: photoProvider(pending?.photo ?? me?.photoUrl),
                        ),
                        PositionedDirectional(
                          end: -2,
                          bottom: 0,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Palette.ink,
                              border: Border.all(color: Palette.card, width: 2),
                            ),
                            child: Icon(
                              AppIcons.camera,
                              size: 14,
                              color: Palette.onInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isPhoneWidth(context))
                        const Padding(padding: EdgeInsets.only(top: .5)),
                      Text(
                        greeting,
                        style: text.bodyMedium?.copyWith(
                          fontSize: 15,
                          color: Palette.muted,
                        ),
                      ),
                      Seat(
                        phone: .8,
                        upright: 1,
                        big: 1.5,
                        child: NameText(
                          name,
                          maxLines: 3,
                          style: text.headlineSmall?.copyWith(
                            fontSize: 22,
                            fontFamily: isArabic(context) ? null : Fonts.title,
                            letterSpacing: isArabic(context)
                                ? 0
                                : isPhoneWidth(context)
                                ? -.19
                                : isRoomyScreen(context)
                                ? -.35
                                : -.28,
                            fontWeight: FontWeight.w600,
                            height: headLine(context, 1.25),
                          ),
                        ),
                      ),
                      const Padding(padding: EdgeInsets.only(top: 2)),
                      if (me != null)
                        Text(
                          ar ? me!.titleAr : me!.titleFr,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            color: Palette.link,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (pending != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.l,
                vertical: 10,
              ),
              color: Palette.soft(Palette.accent),
              child: Row(
                children: [
                  Icon(
                    AppIcons.hourglassMedium,
                    size: 18,
                    color: Palette.accent,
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
                      style: TextStyle(color: Palette.accent),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: isPhoneWidth(context)
                ? EdgeInsets.fromLTRB(
                    23,
                    13 - arabicAir(context, 1.8),
                    23,
                    23.5,
                  )
                : const EdgeInsets.fromLTRB(27, 12, 27, 27),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.myStatus,
                  style: text.titleSmall?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: isArabic(context) ? 0 : -.26,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    top: isPhoneWidth(context)
                        ? 7 + arabicAir(context, 3.4)
                        : 9,
                  ),
                ),
                Row(
                  children: [
                    for (final (i, p) in Presence.values.indexed) ...[
                      if (i > 0) const SizedBox(width: Space.s),
                      Expanded(
                        child: _PresenceTile(
                          presence: p,
                          chosen: presence == p,
                          onTap: me == null
                              ? null
                              : () => service.setPresence(p),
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

/// « Au bureau », « En réunion », « Absent »: a lamp over its word, its
/// colour on the frame once chosen.
class _PresenceTile extends StatelessWidget {
  const _PresenceTile({
    required this.presence,
    required this.chosen,
    required this.onTap,
  });
  final Presence presence;
  final bool chosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = presenceColor(presence);
    final shape = BorderRadius.circular(12);
    return Semantics(
      selected: chosen,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.xs,
              vertical: Space.s,
            ),
            decoration: BoxDecoration(
              borderRadius: shape,
              color: chosen
                  ? Color.alphaBlend(color.withValues(alpha: .1), Palette.card)
                  : Palette.card,
              border: Border.all(color: chosen ? color : Palette.edge),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                ),
                const Padding(padding: EdgeInsets.only(top: 7)),
                Text(
                  presenceName(l, presence),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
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
    final calls = ref
        .watch(clearedProvider)
        .keep(
          (ref.watch(todaySummonsProvider).value ?? const <Summon>[]).where(
            (s) => s.toPersonId == personId,
          ),
          Clearable.summon,
        );
    return BoxSection(
      rows: true,
      heading: ToneTitle(
        label: l.myCalls,
        tone: BoxTone.progress,
        icon: AppIconsFill.megaphoneSimple,
      ),
      child: calls.isEmpty
          ? Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Space.m,
                vertical: isPhoneWidth(context) ? 7 : 11.4,
              ),
              child: EmptyState(
                icon: AppIcons.megaphoneSimple,
                message: l.noCallsToday,
              ),
            )
          : Column(
              children: [
                for (final (k, s) in calls.take(4).indexed)
                  Hairline(
                    shown: k > 0,
                    child: SwipeRow(
                      clear: s.isOpen ? null : Clearable.summon(s),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 19,
                          vertical: isRoomyScreen(context) ? 13 : 14,
                        ),
                        child: Row(
                          children: [
                            Text(
                              hm(context, s.createdAt),
                              style: text.bodyLarge?.copyWith(
                                fontSize: 15,
                                height: 1.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsetsDirectional.only(end: 14),
                            ),
                            Expanded(
                              child: Text(
                                officeName(l, s.fromName),
                                style: text.bodyLarge?.copyWith(
                                  fontSize: 15,
                                  height: 1.5,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: Space.s),
                            Pill(
                              label: summonStatusName(l, s),
                              color: summonStatusColor(s.status),
                              icon: summonStatusIcon(s.status),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// What one can ask the office for: the audience in blue, the meeting in
/// white.
class _Ask extends StatelessWidget {
  const _Ask({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    this.main = false,
  });
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onTap;
  final bool main;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fg = main ? Palette.onInk : Palette.text;
    return Pressable(
      radius: Radii.boxPhone,
      semanticLabel: title,
      onTap: onTap,
      child: Container(
        padding: isPhoneWidth(context)
            ? const EdgeInsets.fromLTRB(17, 17, 17, 17)
            : EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 22 - arabicWide(context, 1, 1),
              ),
        decoration: main
            ? cardDecoration(context)
                  .copyWith(color: Palette.ink, border: const Border())
            : cardDecoration(context),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.inner),
                color: main
                    ? Palette.onInk.withValues(alpha: .14)
                    : Palette.soft(Palette.info),
              ),
              child: Icon(icon, size: 24, color: main ? fg : Palette.info),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: text.titleLarge?.copyWith(
                      fontSize: 17,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      top: isPhoneWidth(context) ? 3 : 1,
                    ),
                  ),
                  Text(
                    body,
                    style: text.bodySmall?.copyWith(
                      fontSize: 14,
                      height: 1.4,
                      color: main ? fg : Palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.m),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? AppIcons.caretLeft
                  : AppIcons.caretRight,
              size: 18,
              color: fg,
            ),
          ],
        ),
      ),
    );
  }
}
