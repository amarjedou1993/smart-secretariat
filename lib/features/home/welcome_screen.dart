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
                  child: _PhoneTop(
                    greeting: greeting,
                    name: firstName,
                    now: now,
                    initials: user?.initials ?? '',
                  ),
                ),
                const SizedBox(height: 20),
                Reveal(index: 1, child: _SearchPill(hint: l.searchHint)),
                const SizedBox(height: 24),
                Reveal(
                  index: 2,
                  child: _Shortcuts(
                    items: [for (final q in quick) (q.$1, q.$2, q.$4)],
                  ),
                ),
                const SizedBox(height: 24),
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
                // Key figures: a row on wide screens, a swipeable strip on phones.
                if (phone)
                  Reveal(
                    index: 3,
                    child: _StatsBoard(
                      items: [
                        for (var i = 0; i < stats.length; i++)
                          (
                            stats[i].$2,
                            stats[i].$3,
                            stats[i].$4,
                            _accents[i % _accents.length],
                          ),
                      ],
                    ),
                  )
                else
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
                if (upcoming != null) ...[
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
                const SizedBox(height: Space.xl),
                BoxSection(
                  heading: _SectionTitle(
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
  const _SectionTitle({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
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
class _PhoneTop extends ConsumerWidget {
  const _PhoneTop({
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
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  date,
                  style: text.labelMedium?.copyWith(
                    color: Palette.gold,
                    letterSpacing: .6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  greeting,
                  style: text.displaySmall?.copyWith(fontSize: 30, height: 1.1),
                ),
                if (name.isNotEmpty)
                  Text(
                    isolate(name),
                    style: text.displaySmall?.copyWith(
                      fontSize: 30,
                      height: 1.15,
                      color: Palette.goldLight,
                    ),
                  ),
                const SizedBox(height: 12),
                const MinisterAvailability(),
              ],
            ),
          ),
          const SizedBox(width: Space.m),
          const HeaderTools(),
          const SizedBox(width: 12),
          GoldAvatar(initials: initials, size: 44),
        ],
      ),
    );
  }
}

/// The signature Airbnb search pill: one tap opens the directory search.
class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.hint});
  final String hint;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: 32,
    semanticLabel: hint,
    onTap: () => context.go('/directory'),
    child: Container(
      height: 60,
      padding: const EdgeInsetsDirectional.only(start: 8, end: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: Palette.surfaceHigh,
        border: Border.all(color: Palette.cardBorder),
        boxShadow: Elevation.lifted,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Palette.gold, Palette.gold]),
            ),
            child: Icon(
              PhosphorIconsBold.magnifyingGlass,
              size: 20,
              color: Palette.night,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: Palette.muted, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A row of round, tinted shortcuts under the search, like Airbnb's
/// categories: the main pages at thumb's reach.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.items});
  final List<(IconData, String, String)> items;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // When they all fit, share the width evenly: no shortcut is cut by
      // the screen edge. Otherwise scroll sideways.
      final fits = items.length * 80.0 <= box.maxWidth;
      // Scrolling: show four and a half, so the half tile says "more".
      final width = fits ? box.maxWidth / items.length : box.maxWidth / 4.5;
      Widget tile(int i) {
        final (icon, label, path) = items[i];
        final accent = _accents[i % _accents.length];
        final style = TextStyle(
          fontSize: 13,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: Palette.text,
        );
        return SizedBox(
          width: width,
          child: Pressable(
            radius: 20,
            semanticLabel: label,
            onTap: () => context.go(path),
            child: Column(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [accent, Color.lerp(accent, Palette.night, .25)!],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: .28),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 26, color: Palette.night),
                ),
                const SizedBox(height: 8),
                // Two short lines for two words ("Salle d'attente"); one
                // word is never broken in the middle ("Convocations"): it
                // shrinks a little instead.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: label.trim().contains(' ')
                      ? Text(
                          label,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: style,
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label, maxLines: 1, style: style),
                        ),
                ),
              ],
            ),
          ),
        );
      }

      return SizedBox(
        height: 112,
        child: fits
            ? Row(children: [for (var i = 0; i < items.length; i++) tile(i)])
            : ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 4),
                itemBuilder: (context, i) => tile(i),
              ),
      );
    },
  );
}

/// Key figures on phones: one calm board, figures side by side, each one
/// opening its page.
class _StatsBoard extends StatelessWidget {
  const _StatsBoard({required this.items});
  final List<(int, String, String, Color)> items;

  @override
  Widget build(BuildContext context) {
    final shown = items.take(4).toList();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
      decoration: boxed(
        context,
        BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          color: Palette.surface,
          border: Border.all(color: Palette.stroke),
          boxShadow: Elevation.card,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < shown.length; i++) ...[
              if (i > 0)
                VerticalDivider(width: 1, thickness: 1, color: Palette.line),
              Expanded(
                child: Pressable(
                  radius: 16,
                  semanticLabel: '${shown[i].$1} ${shown[i].$2}',
                  onTap: () => context.go(shown[i].$3),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      children: [
                        Text(
                          '${shown[i].$1}',
                          style: TextStyle(
                            fontFamily: Fonts.serif,
                            fontSize: 30,
                            height: 1,
                            color: Color.lerp(shown[i].$4, Palette.text, .2),
                            fontFeatures: const [FontFeature.liningFigures()],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          shown[i].$2,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.25,
                            fontWeight: FontWeight.w500,
                            color: Palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Indexes 0..[n) cut into rows of at most [per].
List<List<int>> _statRows(int n, int per) => [
  for (var start = 0; start < n; start += per)
    [for (var i = start; i < n && i < start + per; i++) i],
];
