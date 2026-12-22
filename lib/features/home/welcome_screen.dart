import 'dart:math' as math;

import '../../core/greeting.dart';
import '../../core/office_text.dart';

import 'principal_home.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/admin.dart';
import '../../app/folders.dart';
import '../../app/protocol.dart';
import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../core/photo.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_home.dart';
import '../reception/reception_ui.dart';
import '../../core/widgets/modal.dart';
import '../agenda/agenda_screen.dart'
    show appointmentHeroTag, showAppointmentDetails;
import '../directory/directory_screen.dart' show showPersonDetails, personHero;
import '../staff/my_space_screen.dart';
import '../../app/staff.dart';
import '../reception/availability.dart';

final _peopleProvider = StreamProvider<List<Person>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchPeople(),
);
final _directoratesProvider = StreamProvider<List<Directorate>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchDirectorates(),
);
final _categoriesProvider = StreamProvider<List<StaffCategory>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchCategories(),
);
final _accountsProvider = StreamProvider<List<Account>>((ref) {
  final role = ref.watch(currentUserProvider).value?.role;
  if (role != Role.superAdmin) return Stream.value(<Account>[]);
  return ref.watch(accountRepositoryProvider).watchAll();
});

/// Home: greeting, key figures and quick access.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider).value;
    if (user?.role.onlyMySpace ?? false) return MySpaceScreen();
    if (user?.role.isPrincipal ?? false) return PrincipalHome();
    // Minute precision is enough here: no rebuild of the page every second.
    final now = ref.watch(minuteProvider);
    final role = user?.role;
    final todayCount = role?.seesAgenda ?? false
        ? (ref.watch(todayAgendaProvider).value ?? const <Appointment>[])
              .where((a) => a.status != AppointmentStatus.cancelled)
              .length
        : null;
    final waitingCount = role?.seesVisitors ?? false
        ? ref.watch(waitingVisitsProvider).length
        : null;
    final directorates = {
      for (final d
          in ref.watch(_directoratesProvider).value ?? const <Directorate>[])
        d.id: d,
    };
    final people = [
      for (final p in ref.watch(_peopleProvider).value ?? const <Person>[])
        if (p.role != Role.minister) p,
    ];
    final categories =
        ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final accounts = ref.watch(_accountsProvider).value ?? const <Account>[];
    final isAdmin = user?.role == Role.superAdmin;
    final canManage = user?.role.canManageDirectory ?? false;
    final greeting = greetingFor(l, now);
    final comma = Localizations.localeOf(context).languageCode == 'ar'
        ? '،'
        : ',';
    // The minister is addressed by title, everyone else by first name.
    final firstName = switch (user?.role) {
      Role.minister => l.ministerAddress,
      Role.secretaryGeneral => l.sgAddress,
      _ => (user?.displayName ?? '').split(' ').first,
    };

    final off = ref.watch(modulesOffProvider);
    bool shown(String path) => !off.contains(AppModule.ofPath(path));
    final stats = [
      if (todayCount != null)
        (
          PhosphorIconsFill.calendarBlank,
          todayCount,
          l.statAppointmentsToday,
          '/agenda',
        ),
      if (waitingCount != null)
        (PhosphorIconsFill.armchair, waitingCount, l.statWaiting, '/visitors'),
      if (role?.handlesAudiences ?? false)
        (
          PhosphorIconsFill.handWaving,
          ref.watch(pendingAudiencesProvider).length,
          l.statPendingAudiences,
          '/audiences',
        ),
      if (role?.handlesAudiences ?? false)
        (
          PhosphorIconsFill.signature,
          ref.watch(waitingFoldersProvider).length,
          l.homeToSign,
          '/folders',
        ),
      if (role?.handlesAudiences ?? false)
        (
          PhosphorIconsFill.clipboardText,
          (ref.watch(instructionsProvider).value ?? const [])
              .where((i) => i.isOpen)
              .length,
          l.statOpenInstructions,
          '/instructions',
        ),
      if (!(role?.handlesAudiences ?? false) || todayCount == null)
        (
          PhosphorIconsFill.usersThree,
          people.length,
          l.statPeople,
          '/directory',
        ),
      if (todayCount == null)
        (
          PhosphorIconsFill.squaresFour,
          categories.length,
          l.statCategories,
          canManage ? '/admin/directory' : '/directory',
        ),
      if (isAdmin && todayCount == null)
        (
          PhosphorIconsFill.shieldStar,
          accounts.length,
          l.statAccounts,
          '/admin/accounts',
        ),
    ].where((x) => shown(x.$4)).toList();
    final quick = [
      if (role?.seesAgenda ?? false)
        (
          PhosphorIconsFill.calendarBlank,
          l.navAgenda,
          l.quickAgendaBody,
          '/agenda',
        ),
      if (role?.seesVisitors ?? false)
        (
          PhosphorIconsFill.armchair,
          l.navVisitors,
          l.quickVisitorsBody,
          '/visitors',
        ),
      if (role?.canSummon ?? false)
        (
          PhosphorIconsFill.megaphoneSimple,
          l.navSummons,
          l.quickSummonsBody(headOf(l, ref.watch(officeProvider))),
          '/summons',
        ),
      if (role?.handlesAudiences ?? false)
        (
          PhosphorIconsFill.handWaving,
          l.navAudiences,
          l.quickAudiencesBody,
          '/audiences',
        ),
      if (role?.handlesAudiences ?? false)
        (
          PhosphorIconsFill.clipboardText,
          l.navInstructions,
          l.quickInstructionsBody(headOf(l, ref.watch(officeProvider))),
          '/instructions',
        ),
      (
        PhosphorIconsFill.usersThree,
        l.navDirectory,
        l.quickDirectoryBody,
        '/directory',
      ),
      if (canManage)
        (
          PhosphorIconsFill.notePencil,
          l.navManageDirectory,
          l.quickManageBody,
          '/admin/directory',
        ),
      if (isAdmin)
        (
          PhosphorIconsFill.shieldCheck,
          l.navAccounts,
          l.quickAccountsBody,
          '/admin/accounts',
        ),
    ].where((x) => shown(x.$4)).toList();

    final upcoming = role?.seesAgenda ?? false
        ? ((ref.watch(todayAgendaProvider).value ?? const <Appointment>[])
              .where(
                (a) =>
                    a.status == AppointmentStatus.scheduled &&
                    a.start.add(Duration(minutes: a.minutes)).isAfter(now),
              )
              .toList()
            ..sort((a, b) => a.start.compareTo(b.start)))
        : null;
    final catMap = ref.watch(visitorCategoryMapProvider);

    return AppShell(
      location: '/',
      title: '$greeting$comma $firstName',
      showHeader: false,
      child: LayoutBuilder(
        builder: (context, page) {
          final phone = page.maxWidth < 600;
          return ListView(
            padding: EdgeInsets.only(bottom: pageEndPadding(context)),
            children: [
              if (phone) ...[
                Reveal(
                  child: PhoneHomeTop(
                    greeting: greeting,
                    name: firstName,
                    now: now,
                    initials: user?.initials ?? '',
                  ),
                ),
                const SizedBox(height: Space.m),
              ] else ...[
                Reveal(
                  child: _HeroBanner(
                    greeting: '$greeting$comma $firstName',
                    now: now,
                    subtitle: isAdmin ? l.adminHomeSubtitle : null,
                  ),
                ),
                const SizedBox(height: Space.l),
              ],
              if (isAdmin)
                const AdminOverview()
              else ...[
                // Phones: today's programme, then one coloured box per
                // subject (Amar's pick, 22 Dec).
                if (phone) ...[
                  if (upcoming != null) ...[
                    Reveal(
                      index: 2,
                      child: _ProgrammeBox(
                        items: upcoming,
                        now: now,
                        canEdit: role?.canManageAgenda ?? false,
                      ),
                    ),
                    const SizedBox(height: Space.sm),
                  ],
                  Reveal(
                    index: 3,
                    child: ToneTileRow(
                      tiles: [
                        for (final s in stats)
                          if (_firstTiles.contains(s.$4))
                            _phoneTile(context, ref, s),
                      ],
                    ),
                  ),
                  if (stats.any((s) => s.$4 == '/instructions')) ...[
                    const SizedBox(height: Space.sm),
                    const Reveal(index: 4, child: _InstructionsBox()),
                  ],
                  if (stats.any((s) => _isOtherTile(s.$4))) ...[
                    const SizedBox(height: Space.sm),
                    ToneTileRow(
                      tiles: [
                        for (final s in stats)
                          if (_isOtherTile(s.$4)) _phoneTile(context, ref, s),
                      ],
                    ),
                  ],
                ] else
                  // One row when each tile keeps its label whole; on a portrait
                  // tablet, two balanced rows (3 + 2) instead of broken words.
                  // Mockup: the figures sit together in one box.
                  Container(
                    padding: const EdgeInsets.all(Space.sm),
                    decoration: cardDecoration(context),
                    child: BoxLevel.inside(
                      context,
                      Column(
                        children: [
                          for (final row in _statRows(
                            stats.length,
                            page.maxWidth >= 900 ? stats.length : 3,
                          )) ...[
                            if (row.first > 0) SizedBox(height: Space.s),
                            Row(
                              children: [
                                for (final i in row) ...[
                                  if (i != row.first) SizedBox(width: Space.s),
                                  Expanded(
                                    child: Reveal(
                                      index: 1 + i,
                                      child: _StatTile(
                                        icon: stats[i].$1,
                                        value: stats[i].$2,
                                        label: stats[i].$3,
                                        accent: _accents[i % _accents.length],
                                        onTap: () => context.go(stats[i].$4),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                if (upcoming != null && !phone) ...[
                  SizedBox(height: Space.xl),
                  BoxSection(
                    heading: _SectionTitle(
                      title: l.upNext,
                      action: l.seeAll,
                      onAction: () => context.go('/agenda'),
                    ),
                    child: upcoming.isEmpty
                        ? GlassCard(
                            padding: EdgeInsets.all(Space.l),
                            child: Row(
                              children: [
                                IconBadge(PhosphorIconsBold.coffee),
                                const SizedBox(width: Space.m),
                                Expanded(
                                  child: Text(
                                    l.noMoreToday,
                                    style: text.bodyLarge,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, list) => SizedBox(
                              // The text rows grow with the system text size.
                              height:
                                  96 +
                                  MediaQuery.textScalerOf(context).scale(80),
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                clipBehavior: lookBoxed
                                    ? Clip.hardEdge
                                    : Clip.none,
                                itemCount: upcoming.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: Space.m),
                                itemBuilder: (context, i) => SizedBox(
                                  // Wide: three cards share the row, as in the
                                  // mockup; more scroll sideways.
                                  width: phone
                                      ? page.maxWidth * .8
                                      : math.max(
                                          260,
                                          (list.maxWidth - 2 * Space.m) / 3,
                                        ),
                                  child: _UpcomingCard(
                                    appointment: upcoming[i],
                                    category: catMap[upcoming[i].categoryId],
                                    now: now,
                                    first: i == 0,
                                    // That appointment, not the whole agenda.
                                    onTap: () => showAppointmentDetails(
                                      context,
                                      upcoming[i],
                                      canEdit: role?.canManageAgenda ?? false,
                                      fromCard: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
                if (!phone) ...[
                  const SizedBox(height: Space.xl),
                  BoxSection(
                    heading: _SectionTitle(title: l.quickAccess),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final cols = box.maxWidth >= 1100
                            ? 4
                            : (box.maxWidth >= 700 ? 3 : 2);
                        const gap = 14.0;
                        final w = (box.maxWidth - gap * (cols - 1)) / cols;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (var i = 0; i < quick.length; i++)
                              SizedBox(
                                width: w,
                                child: Reveal(
                                  index: 5 + i,
                                  child: _QuickCard(
                                    icon: quick[i].$1,
                                    title: quick[i].$2,
                                    body: quick[i].$3,
                                    accent: _accents[i % _accents.length],
                                    compact: phone,
                                    onTap: () => context.go(quick[i].$4),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
                SizedBox(height: phone ? Space.sm : Space.xl),
                BoxSection(
                  heading: _SectionTitle(
                    tone: BoxTone.people,
                    icon: PhosphorIconsFill.usersThree,
                    title: l.recentlyAdded,
                    action: l.seeAll,
                    onAction: () => context.go('/directory'),
                  ),
                  child: SizedBox(
                    height: phone ? 236 : 262,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: lookBoxed ? Clip.hardEdge : Clip.none,
                      itemCount: people.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: Space.m),
                      itemBuilder: (context, i) {
                        final p = people[i];
                        final ar =
                            Localizations.localeOf(context).languageCode ==
                            'ar';
                        return SizedBox(
                          width: phone ? 150 : 170,
                          child: Pressable(
                            radius: 22,
                            semanticLabel: p.fullName,
                            // Straight to this person's card, not the list.
                            onTap: () => showPersonDetails(
                              context,
                              p,
                              directorates[p.directorateId],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(22),
                                      boxShadow: Elevation.card,
                                    ),
                                    child: personHero(
                                      p,
                                      child: PersonPortrait(
                                        name: p.fullName,
                                        initials: p.initials,
                                        photo: photoProvider(p.photoUrl),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 12),
                                NameText(
                                  p.fullName,
                                  style: text.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  ar ? p.titleAr : p.titleFr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Accent tones that give each tile its own colour, all in the palette.
List<Color> get _accents => [
  Palette.gold,
  Palette.muted, // sage
  Palette.accent, // sand
  Palette.info, // desert sky
  Palette.urgent, // dune rose
  Palette.ok, // acacia
];

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.action,
    this.onAction,
    this.tone,
    this.icon,
    this.quiet = false,
  });

  /// The link is a plain grey figure, as « 6 rendez-vous ».
  final bool quiet;
  final BoxTone? tone;
  final IconData? icon;

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    if (tone != null && icon != null && tonedTitles(context)) {
      return ToneTitle(
        label: title,
        tone: tone!,
        icon: icon!,
        trailing: action == null
            ? null
            : quiet
            ? TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: Palette.muted,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                  textStyle: Theme.of(context).textTheme.bodySmall,
                ),
                child: Text(action!),
              )
            : LinkButton(label: action!, onPressed: onAction),
      );
    }
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: isInnerBox(context)
                  ? boxTitleStyle(context)
                  : text.headlineSmall,
            ),
          ),
        ),
        if (action != null) LinkButton(label: action!, onPressed: onAction),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final int value;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: '$value $label',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: boxed(
          context,
          BoxDecoration(
            // Plain white tile (an inner grey box when it sits in a
            // box): colour lives in the small icon only.
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Palette.border),
            color: Palette.card,
            boxShadow: Elevation.card,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(icon, size: 22, color: Palette.muted),
                const Spacer(),
                CountUp(
                  value,
                  style: TextStyle(
                    fontFamily: Fonts.serif,
                    fontSize: 38,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.8,
                    height: 1,
                    color: Palette.text,
                    fontFeatures: const [FontFeature.liningFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Room for two lines in every tile, so a long label never
                // makes one tile taller than its neighbours.
                Expanded(
                  child: SizedBox(
                    height: MediaQuery.textScalerOf(context).scale(36),
                    child: Align(
                      alignment: AlignmentDirectional.bottomStart,
                      child: Text(
                        label,
                        style: text.bodyMedium?.copyWith(
                          color: Palette.text,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? PhosphorIconsBold.arrowLeft
                      : PhosphorIconsBold.arrowRight,
                  size: 16,
                  color: Palette.muted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One of today's next appointments, as a rich card in a carousel.
class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({
    required this.appointment,
    required this.category,
    required this.now,
    required this.first,
    required this.onTap,
  });

  final Appointment appointment;
  final VisitorCategory? category;
  final DateTime now;
  final bool first;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final a = appointment;
    final ongoing = !a.start.isAfter(now);
    return cardHero(
      tag: appointmentHeroTag(a),
      child: Pressable(
        onTap: onTap,
        semanticLabel: a.visitorName,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: boxed(
            context,
            BoxDecoration(
              // Mockup: the next one white with a thin amber frame, the
              // later ones soft grey.
              borderRadius: BorderRadius.circular(Radii.card),
              border: first
                  ? Border.all(color: Palette.accent, width: 1.5)
                  : null,
              color: first ? Palette.card : Palette.inner,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    hm(context, a.start),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: Fonts.sans,
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -.6,
                      height: 1,
                      color: first ? Palette.accent : Palette.text,
                      fontFeatures: const [FontFeature.liningFigures()],
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  // While it runs, the live pill takes the length's place:
                  // it never shares the row, so it never gets cut.
                  if (ongoing)
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Pill(
                          label: l.now,
                          color: Palette.alert,
                          filled: true,
                        ),
                      ),
                    )
                  else ...[
                    Expanded(
                      child: Text(
                        '\u2066${duration(l, Duration(minutes: a.minutes))}\u2069',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall,
                      ),
                    ),
                  ],
                ],
              ),
              const Spacer(),
              NameText(a.visitorName, style: text.titleLarge),
              const SizedBox(height: 4),
              Text(
                a.organisation ?? a.subject ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (category != null || !a.kind.isVisit)
                    Flexible(
                      child: AppointmentPill(
                        appointment: a,
                        category: category,
                      ),
                    ),
                  if (a.urgent) ...[
                    const SizedBox(width: Space.s),
                    const UrgentPill(),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.accent,
    required this.compact,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color accent;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: title,
      // Ivoire: a calm row tile, the colour only in its small square.
      child: Container(
        height: compact ? 88 : 96,
        padding: EdgeInsets.symmetric(horizontal: compact ? 14 : Space.m),
        decoration: boxed(
          context,
          BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Palette.border),
            color: Palette.card,
            boxShadow: Elevation.card,
          ),
        ),
        child: Row(
          children: [
            IconBadge(icon, color: accent, size: compact ? 40 : 44),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    body,
                    style: text.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.s),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? PhosphorIconsBold.caretLeft
                  : PhosphorIconsBold.caretRight,
              size: 16,
              color: Palette.muted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Welcome banner: greeting in both languages, live time, date, and the
/// sun's course over a sky tinted by the hour.
class _HeroBanner extends ConsumerWidget {
  const _HeroBanner({required this.greeting, required this.now, this.subtitle});

  final String greeting;
  final DateTime now;

  /// Shown instead of the Minister's availability (super-administrator).
  final String? subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final locale = ar ? 'ar' : 'fr';
    final hhmm = latinDigits(DateFormat.Hm(locale).format(now));
    final date = withHijri(
      latinDigits(DateFormat.yMMMMEEEEd(locale).format(now)),
      ref.watch(hijriTodayProvider),
      ar: ar,
    );

    // Mockup « Bonjour, Secrétariat »: no banner box. The date, a large
    // greeting and the status on the page itself; the clock in light
    // figures on the other side; the bell beside it.
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 760;
        final words = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              date[0].toUpperCase() + date.substring(1),
              style: text.bodyLarge?.copyWith(
                color: Palette.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: Space.s),
            Text(
              greeting,
              style: (wide ? text.displaySmall : text.headlineMedium)?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: Space.sm),
            if (subtitle != null)
              Text(
                subtitle!,
                style: text.bodyLarge?.copyWith(color: Palette.muted),
              )
            else
              const MinisterAvailability(large: true),
          ],
        );
        return Padding(
          padding: const EdgeInsets.only(top: Space.s),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: words),
              const SizedBox(width: Space.l),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const HeaderTools(),
                  if (wide) ...[
                    const SizedBox(height: Space.sm),
                    Text(hhmm, style: _clock(46)),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

TextStyle _clock(double size) => TextStyle(
  fontFamily: Fonts.sans,
  fontSize: size,
  fontWeight: FontWeight.w200,
  height: 1,
  color: Palette.text,
  fontFeatures: const [
    FontFeature.liningFigures(),
    FontFeature.tabularFigures(),
  ],
);

/// Phone home, top: date, a large greeting and the person's initials, the
/// way Airbnb opens on a single confident line of type.
/// Top of the home on phones: availability and tools on one line, then the
/// date and the greeting.
class PhoneHomeTop extends ConsumerWidget {
  const PhoneHomeTop({
    super.key,
    required this.greeting,
    required this.name,
    required this.now,
    required this.initials,
  });

  final String greeting;
  final String name;
  final DateTime now;
  final String initials;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = withHijri(
      latinDigits(DateFormat.MMMMEEEEd(locale).format(now)),
      ref.watch(hijriTodayProvider),
      ar: locale.startsWith('ar'),
    );
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final big = text.displaySmall?.copyWith(
      fontSize: 32,
      height: 1.15,
      fontWeight: FontWeight.w700,
      letterSpacing: rtl ? null : -.6,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: MinisterAvailability(),
              ),
            ),
            const SizedBox(width: Space.s),
            const HeaderTools(),
            const SizedBox(width: Space.s),
            GoldAvatar(initials: initials, size: 44),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.xs, Space.m, Space.xs, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date.toUpperCase(),
                style: text.labelMedium?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Palette.muted,
                  letterSpacing: rtl ? 0 : .6,
                ),
              ),
              const SizedBox(height: Space.xs),
              Text(
                name.isEmpty ? greeting : '$greeting${rtl ? '،' : ','}',
                style: big,
              ),
              if (name.isNotEmpty) Text(isolate(name), style: big),
            ],
          ),
        ),
      ],
    );
  }
}

/// Indexes 0..[n) cut into rows of at most [per].
List<List<int>> _statRows(int n, int per) => [
  for (var start = 0; start < n; start += per)
    [for (var i = start; i < n && i < start + per; i++) i],
];

const _firstTiles = {'/visitors', '/folders'};
bool _isOtherTile(String path) =>
    !_firstTiles.contains(path) && path != '/agenda' && path != '/instructions';

/// Phones: one figure of the day in its subject's colour, with what makes
/// it useful at a glance (who waits, how many are urgent).
Widget _phoneTile(
  BuildContext context,
  WidgetRef ref,
  (IconData, int, String, String) stat,
) {
  final (icon, value, label, path) = stat;
  final l = AppLocalizations.of(context);
  final small = Theme.of(context).textTheme.bodySmall
      ?.copyWith(color: Palette.muted, fontWeight: FontWeight.w500);
  void open() => context.go(path);
  switch (path) {
    case '/visitors':
      final waiting = ref.watch(waitingVisitsProvider);
      return ToneTile(
        label: l.navVisitorsShort,
        tone: BoxTone.waiting,
        icon: icon,
        value: value,
        unit: l.homeVisitors(value),
        detail: waiting.isEmpty ? null : _Faces(waiting.take(4).toList()),
        onTap: open,
      );
    case '/folders':
      final urgent = ref
          .watch(waitingFoldersProvider)
          .where((f) => f.priority != FolderPriority.normal)
          .length;
      return ToneTile(
        label: l.navFoldersShort,
        tone: BoxTone.folders,
        icon: icon,
        value: value,
        // The ring is the share of urgent folders.
        side: _Ring(
          part: value == 0 ? 0 : urgent / value,
          color: BoxTone.folders.fill,
        ),
        detail: Text(l.homeUrgentOf(urgent), style: small),
        onTap: open,
      );
    default:
      return ToneTile(
        label: path == '/audiences' ? l.navAudiences : label,
        tone: path == '/audiences' ? BoxTone.people : BoxTone.progress,
        icon: icon,
        value: value,
        detail: path == '/audiences' ? Text(l.statWaiting, style: small) : null,
        onTap: open,
      );
  }
}

/// Who waits, as overlapping portraits (initials without a photo).
class _Faces extends StatelessWidget {
  const _Faces(this.visits);
  final List<Visit> visits;

  @override
  Widget build(BuildContext context) => Semantics(
    label: visits.map((v) => v.visitorName).join(', '),
    excludeSemantics: true,
    child: SizedBox(
      height: 28,
      child: Stack(
        children: [
          for (final (i, v) in visits.indexed)
            PositionedDirectional(
              start: i * 24.0,
              child: GoldAvatar(
                initials: initialsOf(v.visitorName),
                size: 28,
                photo: photoProvider(v.photo),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Ring extends StatelessWidget {
  const _Ring({required this.part, required this.color});
  final double part;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 56,
      child: Padding(
        padding: const EdgeInsets.all(Space.xs),
        child: CircularProgressIndicator(
          value: part,
          strokeWidth: 8,
          strokeCap: StrokeCap.round,
          color: color,
          backgroundColor: color.withValues(alpha: .18),
        ),
      ),
    ),
  );
}

/// Phones: what is next today, one line per appointment.
class _ProgrammeBox extends ConsumerWidget {
  const _ProgrammeBox({
    required this.items,
    required this.now,
    required this.canEdit,
  });
  final List<Appointment> items;
  final DateTime now;
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final cats = ref.watch(visitorCategoryMapProvider);
    final shown = items.take(3).toList();
    return BoxSection(
      rows: true,
      tallHeading: true,
      heading: _SectionTitle(
        title: l.upNext,
        tone: BoxTone.agenda,
        icon: PhosphorIconsFill.calendarBlank,
        quiet: true,
        action: l.homeAppointments(items.length),
        onAction: () => context.go('/agenda'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.m,
                Space.s,
                Space.m,
                Space.m,
              ),
              child: Text(
                l.noMoreToday,
                style: text.bodyLarge?.copyWith(color: Palette.muted),
              ),
            ),
          for (final (i, a) in shown.indexed)
            GroupedItem(
              index: i,
              child: _ProgrammeRow(
                appointment: a,
                category: cats[a.categoryId],
                live: !now.isBefore(a.start),
                onTap: () =>
                    showAppointmentDetails(context, a, canEdit: canEdit),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProgrammeRow extends StatelessWidget {
  const _ProgrammeRow({
    required this.appointment,
    required this.category,
    required this.live,
    required this.onTap,
  });
  final Appointment appointment;
  final VisitorCategory? category;
  final bool live;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final a = appointment;
    return Pressable(
      radius: Radii.inner,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.m,
          vertical: Space.sm,
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Text(
                hm(context, a.start),
                style: text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: live ? BoxTone.agenda.ink : Palette.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: Space.sm),
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: appointmentColor(a, category),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NameText(
                      a.visitorName,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      facts([
                        appointmentTypeName(context, a, category),
                        if (live) l.now.toLowerCase(),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: Palette.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Phones: how many instructions are done, and this week's deadlines as
/// small bars (solid = done).
class _InstructionsBox extends ConsumerWidget {
  const _InstructionsBox();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(minuteProvider);
    final all = [
      for (final i
          in ref.watch(instructionsProvider).value ?? const <Instruction>[])
        if (i.status != InstructionStatus.cancelled) i,
    ];
    final done = all.where((i) => !i.isOpen).length;
    final late = all.where((i) => i.isLate(now)).length;
    final validate = all
        .where((i) => i.status == InstructionStatus.done)
        .length;
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final locale = Localizations.localeOf(context).toLanguageTag();
    final days = [
      for (var d = 0; d < 7; d++)
        () {
          final day = DateTime(monday.year, monday.month, monday.day + d);
          final due = all.where(
            (i) => i.dueAt != null && DateUtils.isSameDay(i.dueAt, day),
          );
          return (
            DateFormat.EEEEE(locale).format(day),
            due.where((i) => !i.isOpen).length,
            due.length,
          );
        }(),
    ];
    final top = days.map((d) => d.$3).fold(1, math.max);
    final color = BoxTone.instructions.fill;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.go('/instructions'),
        child: Container(
          padding: const EdgeInsets.all(Space.m),
          decoration: cardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ToneTitle(
                label: l.navInstructions,
                tone: BoxTone.instructions,
                trailing: Text(
                  l.homeDueWeek,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: Palette.muted),
                ),
                icon: PhosphorIconsFill.clipboardText,
              ),
              const SizedBox(height: Space.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: '$done',
                            style: text.displaySmall?.copyWith(
                              fontSize: 34,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              color: Palette.text,
                            ),
                            children: [
                              TextSpan(
                                text: ' ${l.homeDoneOf(all.length)}',
                                style: text.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: Palette.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Space.xs),
                        Text(
                          l.homeInsDetail(late, validate),
                          style: text.bodySmall?.copyWith(color: Palette.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  // The figures beside it say the same in words.
                  ExcludeSemantics(
                    child: SizedBox(
                      width: 128,
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final (name, ok, due) in days)
                                Expanded(
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 12,
                                        height: due == 0 ? 4 : 40.0 * due / top,
                                        clipBehavior: Clip.antiAlias,
                                        alignment: Alignment.bottomCenter,
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: .28),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: due == 0
                                            ? null
                                            : FractionallySizedBox(
                                                heightFactor: ok / due,
                                                child: ColoredBox(
                                                  color: color,
                                                  child:
                                                      const SizedBox.expand(),
                                                ),
                                              ),
                                      ),
                                      const SizedBox(height: Space.xs),
                                      Text(
                                        name,
                                        style: text.labelSmall?.copyWith(
                                          letterSpacing: 0,
                                          color: Palette.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
