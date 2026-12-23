import 'welcome_screen.dart' show PhoneHomeTop;
import '../../app/speeches.dart' show callTargetsProvider;
import '../voice/voice_ui.dart';
import '../../core/greeting.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show modulesOffProvider;
import '../../app/folders.dart';
import '../../app/protocol.dart';
import '../../app/meetings.dart';
import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../app/staff.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/animated_items.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart' show isPhoneWidth;
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../core/office_text.dart' show instructionName;
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../agenda/agenda_screen.dart' show showAppointmentDetails;
import '../folders/folders_screen.dart'
    show showFolderSheet, signFolder, visaFolder, waitedFor;
import '../meetings/meetings_screen.dart' show showMeetingSheet;
import '../office/office_board_screen.dart';
import '../office/office_boxes.dart' show BoardEditing;
import '../reception/availability.dart';
import '../reception/reception_ui.dart';
import '../staff/instructions_screen.dart'
    show askNote, showInstructionSheet, showNewInstruction;
import '../summons/bring_in.dart';
import '../staff/staff_ui.dart' show showAudienceSheet;

/// Home of the head of an office (the minister, the SG). Airbnb's "Today":
/// what is happening now, what waits for a decision, and the day ahead.
/// Nothing else: the rest is one tab away.
class PrincipalHome extends ConsumerWidget {
  const PrincipalHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The big screen of the office, with its boxes to arrange.
    if (boardShown(context, ref)) return const OfficeBoardScreen();
    final l = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider).value;
    final now = ref.watch(minuteProvider);
    final office = ref.watch(officeProvider);
    final greeting = greetingFor(l, now);
    final address = office == Office.sg ? l.sgAddress : l.ministerAddress;
    return AppShell(
      location: '/',
      title: '$greeting, $address',
      showHeader: false,
      child: LayoutBuilder(
        builder: (context, page) {
          final phone = page.maxWidth < 600;
          final wide = page.maxWidth >= 760;
          final decide = _DecideSection();
          final today = const _TodaySection();
          return PageListView(
            padding: EdgeInsets.only(
              top: phone || MediaQuery.sizeOf(context).width < 1000
                  ? 0
                  : Space.xl2,
              bottom: pageEndPadding(context),
            ),
            children: [
              _Top(
                greeting: greeting,
                address: address,
                now: now,
                initials: user?.initials ?? '',
                phone: phone,
              ),
              Padding(
                padding: EdgeInsets.only(
                  top:
                      sectionGap(context) +
                      (phone
                          ? 5
                          : MediaQuery.sizeOf(context).width < 1000
                          ? 2
                          : 4),
                ),
              ),
              const HomeNowCard(),
              SizedBox(height: sectionGap(context, Space.xl2)),
              const _Calling(),
              SizedBox(height: sectionGap(context, Space.xl2)),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 132, child: decide),
                    const SizedBox(width: Space.xl2),
                    Expanded(flex: 100, child: today),
                  ],
                )
              else ...[
                decide,
                SizedBox(height: sectionGap(context, Space.xl2)),
                today,
              ],
            ],
          );
        },
      ),
    );
  }
}

// ---- Top ----------------------------------------------------------------------

class _Top extends ConsumerWidget {
  const _Top({
    required this.greeting,
    required this.address,
    required this.now,
    required this.initials,
    required this.phone,
  });
  final String greeting;
  final String address;
  final DateTime now;
  final String initials;
  final bool phone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = withHijri(
      latinDigits(DateFormat.MMMMEEEEd(locale).format(now)),
      ref.watch(hijriTodayProvider),
      ar: locale.startsWith('ar'),
    );
    final title = pageTitle(
      context,
      text.displaySmall?.copyWith(
        fontSize: phone
            ? 30
            : MediaQuery.sizeOf(context).width < 1000
            ? 40
            : 38,
        height: 1.12,
      ),
    );
    if (phone) {
      return PhoneHomeTop(
        greeting: greeting,
        name: address,
        now: now,
        initials: initials,
      );
    }
    {
      // Wide: the greeting on the reading side, the live clock and the
      // bell balancing it on the other.
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  date,
                  style: text.bodyMedium?.copyWith(
                    color: lookQuiet ? Palette.muted : Palette.gold,
                    fontSize: 15,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    top: MediaQuery.sizeOf(context).width < 1000 ? 10.7 : 7.2,
                  ),
                ),
                Text(greeting, style: title?.copyWith(color: Palette.muted)),
                Text(
                  address,
                  style: title?.copyWith(
                    color: lookQuiet ? Palette.text : Palette.goldLight,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    top: MediaQuery.sizeOf(context).width < 1000 ? 8.6 : 9,
                  ),
                ),
                const MinisterAvailability(),
              ],
            ),
          ),
          const SizedBox(width: Space.l),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Bleed(
                vertical: MediaQuery.sizeOf(context).width < 1000 ? 2 : 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BigScreenButton(),
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: 13.5),
                    ),
                    const HeaderTools(),
                    if (MediaQuery.sizeOf(context).width < 1000) ...[
                      const SizedBox(width: Space.s),
                      const UserDot(),
                    ],
                  ],
                ),
              ),
              // Beside the greeting's two lines, as large letters need.
              Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.sizeOf(context).width < 1000 ? 18 : 20,
                ),
              ),
              const HeaderClock(showDate: false),
            ],
          ),
        ],
      );
    }
  }
}

// ---- Now ----------------------------------------------------------------------

typedef _NowData = (
  String kicker,
  String title,
  String? subtitle,
  String? when,
  Color accent,
  IconData icon,
  Widget? action,
  VoidCallback? onTap,
);

/// The one thing that matters this minute: the audience under way, the
/// visitor waiting, the next appointment, or a calm line.
class HomeNowCard extends ConsumerWidget {
  const HomeNowCard({super.key, this.fill = false});

  /// On the big screen: fills its box, the name larger, the action at the
  /// bottom.
  final bool fill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(minuteProvider);
    final cats = ref.watch(visitorCategoryMapProvider);
    final visits = ref.watch(todayVisitsProvider).value ?? const <Visit>[];
    final inside = [
      for (final v in visits)
        if (v.status == VisitStatus.withHost) v,
    ];
    final waiting = ref.watch(waitingVisitsProvider);
    final agenda = [
      for (final a
          in ref.watch(todayAgendaProvider).value ?? const <Appointment>[])
        if (a.isActive && a.end.isAfter(now)) a,
    ]..sort((a, b) => a.start.compareTo(b.start));
    final reception = ref.read(receptionProvider);

    // The sun while something is still to come, then the day is done, then
    // the evening.
    final (IconData, BoxTone) calm = agenda.isNotEmpty
        ? (AppIconsFill.sun, BoxTone.instructions)
        : now.hour >= 18
        ? (AppIconsFill.moonStars, BoxTone.folders)
        : (AppIconsFill.sealCheck, BoxTone.done);

    // Who, what, when, and one action.
    final _NowData data = switch (()) {
      _ when inside.isNotEmpty => (
        l.homeInAudience,
        facts(inside.map((v) => v.visitorName)),
        inside.first.organisation ??
            categoryName(
              context,
              cats[inside.first.categoryId],
              detail: inside.first.categoryDetail,
            ),
        duration(l, now.difference(inside.first.admittedAt ?? now)),
        Palette.accent,
        AppIcons.doorOpen,
        PillButton(
          label: l.finishVisit,
          kind: PillKind.outline,
          height: 48,
          icon: const Icon(AppIcons.check, size: 18),
          onPressed: () {
            HapticFeedback.mediumImpact();
            for (final v in inside) {
              reception.finish(v);
            }
          },
        ),
        null,
      ),
      _ when waiting.isNotEmpty => (
        l.homeNextVisitor,
        waiting.first.visitorName,
        facts([
          categoryName(
            context,
            cats[waiting.first.categoryId],
            detail: waiting.first.categoryDetail,
          ),
          waiting.first.organisation,
        ]),
        duration(l, now.difference(waiting.first.arrivedAt)),
        Palette.accent,
        categoryIcon(cats[waiting.first.categoryId]),
        PillButton(
          label: l.admit,
          height: 48,
          icon: const Icon(AppIcons.signIn, size: 18),
          onPressed: () {
            HapticFeedback.mediumImpact();
            reception.admit(waiting.first);
          },
        ),
        null,
      ),
      _
          when agenda.isNotEmpty &&
              agenda.first.start.difference(now).inMinutes <= 90 =>
        (
          l.homeNextAppointment,
          agenda.first.visitorName,
          agenda.first.organisation ?? agenda.first.subject,
          agenda.first.start.isAfter(now)
              ? l.homeNextIn(duration(l, agenda.first.start.difference(now)))
              : l.statusNow,
          appointmentColor(agenda.first, cats[agenda.first.categoryId]),
          agenda.first.kind.isVisit
              ? AppIcons.calendarCheck
              : eventKindIcon(agenda.first.kind),
          null,
          () {
            showAppointmentDetails(context, agenda.first, canEdit: true);
          },
        ),
      _ => (
        l.now,
        l.homeCalmTitle,
        agenda.isEmpty
            ? l.homeCalmFree
            : l.homeCalmNext(
                isolate(agenda.first.visitorName),
                hm(context, agenda.first.start),
              ),
        null,
        Palette.muted,
        calm.$1,
        null,
        null,
      ),
    };

    final (kicker, title, subtitle, since, accent, icon, action, onTap) = data;
    // Nothing to do: a white drawing on its colour, as on the home screen.
    final solid = icon == calm.$1 ? calm.$2 : null;
    if (fill) {
      return _NowFill(
        kicker: since == null ? kicker : '$kicker · $since',
        title: title,
        subtitle: subtitle,
        accent: accent,
        icon: icon,
        solid: solid,
        action: action,
        onTap: onTap,
      );
    }
    final phone = isPhoneWidth(context);
    final body = Row(
      crossAxisAlignment: phone && solid == null
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: solid?.fill ?? Palette.soft(accent),
          ),
          child: Icon(
            icon,
            color: solid == null ? accent : BoxTone.onFill,
            size: solid == null ? 24 : 30,
          ),
        ),
        SizedBox(width: phone ? 14 : 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nothing to do needs no state above it.
              if (solid == null) ...[
                Text.rich(
                  TextSpan(
                    text: kicker,
                    children: [
                      if (since != null)
                        TextSpan(
                          text: ' · $since',
                          style: TextStyle(
                            color: Palette.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                    height: headLine(context, 1.4),
                  ),
                ),
                const Padding(padding: EdgeInsets.only(top: 2)),
              ],
              NameText(
                title,
                maxLines: 2,
                style: titleTracking(
                  context,
                  text.headlineSmall?.copyWith(
                    fontSize: phone ? 20 : 22,
                    height: headLine(context, 1.2),
                  ),
                  -.02,
                ),
              ),
              if (subtitle != null && subtitle.isNotEmpty) ...[
                const Padding(padding: EdgeInsets.only(top: 3)),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    color: Palette.muted,
                    fontSize: 15,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Motion.out,
      // The web's own padding and its hairline.
      padding: EdgeInsets.symmetric(
        horizontal: phone ? 19 : 21,
        vertical: phone ? 19 : 21,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cardRadius(context)),
        // A plain white box: the colour lives in the small tile and the
        // state above the name only (mockup « Maintenant »).
        color: Palette.card,
        border: boxEdge(),
        boxShadow: Elevation.card,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final a = action;
          if (a == null) return body;
          // The action sits beside on wide cards, below on narrow ones.
          if (box.maxWidth >= 520) {
            return Row(
              children: [
                Expanded(child: body),
                const SizedBox(width: Space.m),
                a,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [body, a],
          );
        },
      ),
    );
    return Semantics(
      container: true,
      child: onTap == null
          ? card
          : Pressable(onTap: onTap, radius: cardRadius(context), child: card),
    );
  }
}

/// [HomeNowCard] on the big screen: who, in letters one reads from the desk.
class _NowFill extends StatelessWidget {
  const _NowFill({
    required this.kicker,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
    required this.solid,
    required this.action,
    required this.onTap,
  });
  final BoxTone? solid;
  final String kicker;
  final String title;
  final String? subtitle;
  final Color accent;
  final IconData icon;
  final Widget? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NameText(
          title,
          maxLines: 2,
          style: text.displaySmall?.copyWith(fontSize: 30, height: 1.15),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: Space.xs),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodyLarge?.copyWith(color: Palette.muted),
          ),
        ],
      ],
    );
    final body = LayoutBuilder(
      builder: (context, box) {
        final beside = box.maxWidth >= 420;
        return Padding(
          padding: const EdgeInsets.all(Space.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Opacity(
                    opacity: BoardEditing.of(context) ? 0 : 1,
                    child: solid == null
                        ? IconBadge(icon, color: accent, size: 36, iconSize: 20)
                        : ToneIcon(icon, solid!, size: 36),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text(
                      kicker,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(color: accent),
                    ),
                  ),
                ],
              ),
              // The name takes the room there is, and shrinks before it is
              // cut.
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.bottomStart,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, room) => FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.bottomStart,
                            child: SizedBox(width: room.maxWidth, child: words),
                          ),
                        ),
                      ),
                      if (action != null && beside) ...[
                        const SizedBox(width: Space.m),
                        action!,
                      ],
                    ],
                  ),
                ),
              ),
              if (action != null && !beside) ...[
                const SizedBox(height: Space.sm),
                action!,
              ],
            ],
          ),
        );
      },
    );
    return Semantics(
      container: true,
      child: onTap == null
          ? body
          : Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap, child: body),
            ),
    );
  }
}

// ---- « Faire venir » ----------------------------------------------------------

/// The spoken instruction, then the people one tap away.
class _Calling extends ConsumerWidget {
  const _Calling();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final spoken = !ref
        .watch(modulesOffProvider)
        .contains(AppModule.instructions);
    final calls = ref.watch(callTargetsProvider).isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // First and full width: the fastest way to give an instruction.
        if (spoken)
          VoiceInstructionCard(
            onTap: () => showNewInstruction(context, spoken: true),
          ),
        if (spoken && calls) SizedBox(height: sectionGap(context, Space.xl2)),
        if (calls)
          BoxSection(
            heading: ToneTitle(
              label: l.bringIn,
              tone: BoxTone.people,
              icon: AppIconsFill.bellRinging,
            ),
            child: const BringIn(),
          ),
      ],
    );
  }
}

// ---- To decide ----------------------------------------------------------------

/// One thing waiting for the head of the office, from any page.
class DecideItem {
  const DecideItem({
    required this.id,
    required this.rank,
    required this.icon,
    required this.color,
    required this.kind,
    required this.title,
    required this.meta,
    required this.action,
    required this.onAction,
    required this.onOpen,
    required this.link,
  });
  final String id;

  /// The secretariat's page for it, when handed over.
  final String link;

  /// Lower comes first.
  final int rank;
  final IconData icon;
  final Color color;
  final String kind;
  final String title;
  final String meta;
  final String action;
  final VoidCallback onAction;
  final VoidCallback onOpen;
}

/// Everything that waits for the head of the office, most pressing first:
/// folders to sign (or visa), audience and meeting requests, finished
/// instructions to validate. Shared by the home and the « À décider » page.
List<DecideItem> decideItems(BuildContext context, WidgetRef ref) {
  final l = AppLocalizations.of(context);
  final now = ref.watch(minuteProvider);
  final sg = ref.watch(officeProvider) == Office.sg;
  final ar = isArabic(context);
  final off = ref.watch(modulesOffProvider);
  return <DecideItem>[
    if (!off.contains(AppModule.folders))
      for (final f in ref.watch(waitingFoldersProvider))
        DecideItem(
          id: 'f-${f.id}',
          rank: switch (f.priority) {
            FolderPriority.veryUrgent => 0,
            FolderPriority.urgent => f.isLate(now) ? 1 : 3,
            FolderPriority.normal => f.isLate(now) ? 2 : 6,
          },
          icon: AppIcons.signature,
          color: switch (f.priority) {
            FolderPriority.veryUrgent => Palette.alert,
            FolderPriority.urgent => Palette.accent,
            FolderPriority.normal => Palette.muted,
          },
          kind: l.homeKindFolder,
          title: f.subject,
          meta: facts([
            f.fromName(ar),
            waitedFor(l, now.difference(f.receivedAt)),
          ]),
          action: sg ? l.folderVisa : l.folderSign,
          onAction: () =>
              sg ? visaFolder(context, ref, f) : signFolder(context, ref, f),
          onOpen: () => showFolderSheet(context, f),
          link: '/folders',
        ),
    if (!off.contains(AppModule.audiences))
      for (final r in ref.watch(pendingAudiencesProvider))
        DecideItem(
          id: 'a-${r.id}',
          rank: r.urgent ? 1 : 4,
          icon: r.isMeeting ? AppIcons.usersFour : AppIcons.handWaving,
          color: r.urgent ? Palette.alert : Palette.info,
          kind: r.isMeeting ? l.homeKindMeetingRequest : l.homeKindAudience,
          title: r.subject,
          meta: facts([r.fromName, waitedFor(l, now.difference(r.createdAt))]),
          action: l.homeReply,
          onAction: () => showAudienceSheet(context, r, decider: true),
          onOpen: () => showAudienceSheet(context, r, decider: true),
          link: '/audiences',
        ),
    if (!off.contains(AppModule.instructions))
      for (final i in ref.watch(instructionsProvider).value ?? const [])
        if (i.status == InstructionStatus.done)
          DecideItem(
            id: 'i-${i.id}',
            rank: 5,
            icon: AppIcons.clipboardText,
            color: Palette.muted,
            kind: l.homeKindInstruction,
            title: instructionName(l, i),
            meta: i.toName,
            action: l.validate,
            onAction: () {
              HapticFeedback.mediumImpact();
              ref.read(staffServiceProvider).validate(i);
            },
            onOpen: () => showInstructionSheet(context, i, decider: true),
            link: '/instructions',
          ),
  ]..sort((a, b) => a.rank.compareTo(b.rank));
}

/// Items handed to the secretariat during this session (« Confié »).
final delegatedItemsProvider = NotifierProvider<DelegatedItems, Set<String>>(
  DelegatedItems.new,
);

class DelegatedItems extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void add(String id) => state = {...state, id};
}

/// « Confier au secrétariat »: an optional word, then the desk is told.
Future<void> _delegate(
  BuildContext context,
  WidgetRef ref,
  DecideItem it,
) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final note = await askNote(
    context,
    title: l.delegateToDesk,
    hint: l.delegateNoteHint,
    icon: AppIcons.arrowBendUpRight,
    action: l.send,
  );
  if (note == null) return;
  HapticFeedback.mediumImpact();
  await ref
      .read(receptionProvider)
      .delegate(title: it.title, link: it.link, note: note);
  ref.read(delegatedItemsProvider.notifier).add(it.id);
  showActionToast(
    messenger,
    icon: AppIcons.arrowBendUpRight,
    color: Palette.gold,
    title: l.delegateDone,
    body: it.title,
  );
}

class _DecideSection extends ConsumerWidget {
  const _DecideSection();

  /// The home shows the first few; the rest are one tap away.
  static const _shown = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final items = decideItems(context, ref);
    final more = items.length - _shown;
    return BoxSection(
      rows: items.isNotEmpty,
      heading: _Heading(
        title: l.homeDecide,
        count: items.length,
        tone: BoxTone.instructions,
        icon: AppIconsFill.checkCircle,
      ),
      child: items.isEmpty
          ? _DecideNone()
          : _DecideList(
              items: items.take(_shown).toList(),
              footer: more > 0
                  ? InkWell(
                      onTap: () => context.go('/decide'),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: Space.m),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                l.homeDecideMore(more),
                                style: text.labelLarge?.copyWith(
                                  fontSize: 15,
                                  height: isArabic(context) ? 1.2 : null,
                                  color: Palette.gold,
                                ),
                              ),
                            ),
                            SizedBox(width: Space.s),
                            Icon(
                              isArabic(context)
                                  ? AppIcons.caretLeft
                                  : AppIcons.caretRight,
                              size: 14,
                              color: Palette.gold,
                            ),
                          ],
                        ),
                      ),
                    )
                  : null,
            ),
    );
  }
}

class _DecideNone extends StatelessWidget {
  const _DecideNone();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyState(
      roomy: true,
      icon: AppIcons.sealCheck,
      message: l.homeDecideNone,
    );
  }
}

/// One card holding the rows; a decided row folds away.
class _DecideList extends StatelessWidget {
  const _DecideList({required this.items, this.footer});
  final List<DecideItem> items;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final stacked = !isPhoneWidth(context) && box.maxWidth < 520;
        return DecoratedBox(
          decoration: lookBoxed
              ? cardDecoration(context)
              : BoxDecoration(
                  color: Palette.surface,
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(color: Palette.stroke),
                  boxShadow: Elevation.card,
                ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(cardRadius(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedItems(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Column(
                        key: ValueKey(items[i].id),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (i == 0)
                            DecideRow(item: items[i], stacked: stacked)
                          else
                            Hairline(
                              indent: 71,
                              child: DecideRow(
                                item: items[i],
                                stacked: stacked,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                ?footer,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// « À décider »: the whole inbox of the minister or the SG, one tap per
/// decision, and « Confier au secrétariat » for what they won't handle.
class DecideScreen extends ConsumerWidget {
  const DecideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final items = decideItems(context, ref);
    return AppShell(
      location: '/decide',
      title: l.navDecide,
      subtitle: l.decideSubtitle,
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: items.isEmpty
                  ? EmptyState(
                      roomy: true,
                      deep: true,
                      icon: AppIcons.sealCheck,
                      message: l.homeDecideNone,
                    )
                  : _DecideList(items: items),
            ),
          ),
        ],
      ),
    );
  }
}

class DecideRow extends ConsumerWidget {
  const DecideRow({
    super.key,
    required this.item,
    this.narrow,
    this.stacked = false,
  });
  final DecideItem item;

  /// The buttons under the words, at a tablet's sizes: a narrow column.
  final bool stacked;

  /// The buttons under the words, for a narrow box; by default on phones.
  final bool? narrow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final it = item;
    final phone = narrow ?? MediaQuery.sizeOf(context).width < 600;
    final drift = lineDrift(context, [
      (11, 1.4),
      (phone ? 15 : 16, 1.3),
      (13, 1.45),
    ]);
    final handedOver = ref.watch(delegatedItemsProvider).contains(it.id);
    final action = CapsuleButton(label: it.action, onPressed: it.onAction);
    // The second way out: hand it to the secretariat.
    final more = IconButton(
      tooltip: l.delegateToDesk,
      onPressed: handedOver ? null : () => _delegate(context, ref, it),
      icon: Icon(
        isArabic(context)
            ? AppIcons.arrowBendUpLeft
            : AppIcons.arrowBendUpRight,
        size: 20,
        color: handedOver ? Palette.ghost : Palette.muted,
      ),
    );
    final meta = Seat(
      phone: 1,
      upright: 1.5,
      big: 1,
      child: Text(
        handedOver ? l.delegateDone : it.meta,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: text.bodySmall?.copyWith(
          color: handedOver ? Palette.gold : Palette.muted,
        ),
      ),
    );
    return InkWell(
      onTap: it.onOpen,
      child: Padding(
        padding: phone
            ? EdgeInsetsDirectional.fromSTEB(
                13,
                14,
                Space.s,
                12 + drift - arabicAir(context, .4),
              )
            : EdgeInsetsDirectional.fromSTEB(
                17,
                14,
                17,
                (stacked ? 10.5 : 14) +
                    drift -
                    arabicWide(context, stacked ? 2 : 1, -.25),
              ),
        child: Row(
          crossAxisAlignment: phone || stacked
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            IconBadge(
              it.icon,
              color: it.color,
              size: phone ? 36 : 40,
              iconSize: 20,
            ),
            SizedBox(width: phone ? Space.sm : 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    it.kind.toUpperCase(),
                    style: text.labelSmall?.copyWith(color: it.color),
                  ),
                  Padding(
                    padding: phone
                        ? const EdgeInsetsDirectional.only(
                            top: 2.2,
                            end: 5,
                            bottom: 2.8,
                          )
                        : const EdgeInsets.only(top: 3.7, bottom: 1.3),
                    child: Seat(
                      phone: arabicAir(context, 1.6),
                      upright: .9,
                      big: 1.1,
                      child: NameText(
                        it.title,
                        maxLines: 4,
                        style: text.titleMedium?.copyWith(
                          fontWeight: Weights.name,
                          height: headLine(context, 1.3),
                        ),
                      ),
                    ),
                  ),
                  meta,
                  // Always at the same place, row after row.
                  if (phone || stacked) ...[
                    Padding(
                      padding: EdgeInsets.only(
                        top: stacked && !phone ? 13.5 : 10,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: action),
                        more,
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (!phone && !stacked) ...[
              const SizedBox(width: Space.sm),
              action,
              more,
            ],
          ],
        ),
      ),
    );
  }
}

// ---- Today --------------------------------------------------------------------

typedef DayEntry = (
  DateTime,
  DateTime,
  String,
  String?,
  Color,
  IconData,
  VoidCallback,
);

/// Appointments and meetings of today, in order.
List<DayEntry> todayEntries(BuildContext context, WidgetRef ref) {
  final l = AppLocalizations.of(context);
  final now = ref.watch(minuteProvider);
  final cats = ref.watch(visitorCategoryMapProvider);
  final today = DateTime(now.year, now.month, now.day);
  bool isToday(DateTime t) =>
      t.year == today.year && t.month == today.month && t.day == today.day;
  return <DayEntry>[
    for (final a
        in ref.watch(todayAgendaProvider).value ?? const <Appointment>[])
      if (a.isActive || a.status == AppointmentStatus.done)
        (
          a.start,
          a.end,
          a.visitorName,
          appointmentTypeName(context, a, cats[a.categoryId]),
          appointmentColor(a, cats[a.categoryId]),
          appointmentIcon(a, cats[a.categoryId]),
          () => showAppointmentDetails(context, a, canEdit: true),
        ),
    for (final m in ref.watch(meetingsProvider).value ?? const <Meeting>[])
      if (!m.cancelled && isToday(m.start))
        (
          m.start,
          m.end,
          m.title,
          m.location ?? l.homeMeeting,
          Palette.info,
          AppIcons.usersFour,
          () => showMeetingSheet(context, m),
        ),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
}

class _TodaySection extends ConsumerWidget {
  const _TodaySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    final entries = todayEntries(context, ref);

    final timeline = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entries.isEmpty)
          EmptyState(
            roomy: true,
            icon: AppIcons.sunHorizon,
            message: l.homeTodayEmpty,
          )
        else
          for (var i = 0; i < entries.length; i++)
            TimelineRow(
              start: entries[i].$1,
              end: entries[i].$2,
              title: entries[i].$3,
              subtitle: entries[i].$4,
              color: entries[i].$5,
              icon: entries[i].$6,
              onTap: entries[i].$7,
              now: now,
              first: i == 0,
              last: i == entries.length - 1,
            ),
      ],
    );
    return BoxSection(
      rows: true,
      tallHeading: true,
      heading: _Heading(
        tone: BoxTone.agenda,
        icon: AppIconsFill.calendarBlank,
        title: l.homeToday,
        action: l.seeAll,
        onAction: () => context.go('/agenda'),
      ),
      // Boxed look: the timeline sits in its own box inside the section.
      child: lookBoxed
          ? Builder(
              builder: (context) => DecoratedBox(
                decoration: cardDecoration(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  child: timeline,
                ),
              ),
            )
          : timeline,
    );
  }
}

class TimelineRow extends StatelessWidget {
  const TimelineRow({
    super.key,
    required this.start,
    required this.end,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.onTap,
    required this.now,
    this.first = true,
    required this.last,
    this.air = 12,
  });

  /// Over and under the words.
  final double air;
  final DateTime start;
  final DateTime end;
  final String title;
  final String? subtitle;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;
  final DateTime now;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final past = !end.isAfter(now);
    final live = !now.isBefore(start) && now.isBefore(end);
    // Below the words of a neighbour, never cut: a long title takes its
    // second line.
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.field),
      child: Stack(
        children: [
          // The rail from dot to dot.
          if (!last)
            PositionedDirectional(
              start: 80,
              top: 24,
              bottom: 0,
              child: Container(width: 2, color: Palette.line),
            ),
          if (!first)
            PositionedDirectional(
              start: 80,
              top: 0,
              height: 18,
              child: Container(width: 2, color: Palette.line),
            ),
          PositionedDirectional(
            start: 75,
            top: 18,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: live ? Palette.ink : Palette.card,
                border: Border.all(
                  color: live
                      ? Palette.gold
                      : color.withValues(alpha: past ? .4 : 1),
                  width: 2,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(
              top: air,
              bottom:
                  air +
                  lineDrift(context, [
                    (isPhoneWidth(context) ? 15 : 16, readLine(context)),
                    (13, readLine(context)),
                  ]) -
                  arabicWide(context, .7),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // One line in every language ("09:00" wrapped in Arabic).
                SizedBox(
                  width: 100,
                  child: Seat(
                    upright: 1.3,
                    child: Text(
                      hm(context, start),
                      maxLines: 1,
                      softWrap: false,
                      style: text.titleMedium?.copyWith(
                        fontSize: isPhoneWidth(context) ? 15 : 18,
                        height: 1.2,
                        fontWeight: FontWeight.w400,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: past ? Palette.muted : Palette.text,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NameText(
                        title,
                        maxLines: 3,
                        style: text.titleMedium?.copyWith(
                          fontWeight: past ? FontWeight.w500 : FontWeight.w600,
                          color: past ? Palette.muted : null,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(icon, size: 14, color: Palette.muted),
                          const SizedBox(width: Space.xs + 2),
                          Flexible(
                            child: Text(
                              facts([hmRange(context, start, end), subtitle]),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: Palette.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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

// ---- Shared -------------------------------------------------------------------

class _Heading extends StatelessWidget {
  const _Heading({
    required this.title,
    this.count = 0,
    required this.tone,
    required this.icon,
    this.action,
    this.onAction,
  });
  final BoxTone tone;
  final IconData icon;
  final String title;
  final int count;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (tonedTitles(context)) {
      return ToneTitle(
        label: count > 0 ? '$title · $count' : title,
        tone: tone,
        icon: icon,
        trailing: action == null
            ? null
            : LinkButton(label: action!, onPressed: onAction),
      );
    }
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: isInnerBox(context)
                      ? boxTitleStyle(context)
                      : text.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: Space.s),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: Space.s),
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Palette.selected,
                    borderRadius: BorderRadius.circular(Radii.chip),
                  ),
                  child: Text(
                    '$count',
                    style: text.labelMedium?.copyWith(color: Palette.counter),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null) LinkButton(label: action!, onPressed: onAction),
      ],
    );
  }
}
