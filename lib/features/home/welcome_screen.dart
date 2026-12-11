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
import '../../core/theme/daylight.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import '../../core/widgets/modal.dart';
import '../agenda/agenda_screen.dart'
    show appointmentHeroTag, showAppointmentDetails;
import '../directory/directory_screen.dart' show showPersonDetails, personHero;
import '../staff/my_space_screen.dart';
import '../../app/staff.dart';
import '../reception/availability.dart';
import '../notifications/notification_center.dart' show NoticeBell;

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
  if (role != Role.superAdmin) return Stream.value(const <Account>[]);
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
    if (user?.role.onlyMySpace ?? false) return const MySpaceScreen();
    if (user?.role.isPrincipal ?? false) return const PrincipalHome();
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
                  ),
                ),
                const SizedBox(height: Space.l),
              ],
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
                Column(
                  children: [
                    for (final row in _statRows(
                      stats.length,
                      page.maxWidth >= 900 ? stats.length : 3,
                    )) ...[
                      if (row.first > 0) const SizedBox(height: Space.m),
                      Row(
                        children: [
                          for (final i in row) ...[
                            if (i != row.first) const SizedBox(width: Space.m),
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
              if (upcoming != null) ...[
                const SizedBox(height: Space.xl),
                BoxSection(
                  heading: _SectionTitle(
                    title: l.upNext,
                    action: l.seeAll,
                    onAction: () => context.go('/agenda'),
                  ),
                  child: upcoming.isEmpty
                      ? GlassCard(
                          padding: const EdgeInsets.all(Space.l),
                          child: Row(
                            children: [
                              const IconBadge(PhosphorIconsLight.coffee),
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
                      : SizedBox(
                          // The text rows grow with the system text size.
                          height:
                              96 + MediaQuery.textScalerOf(context).scale(80),
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: lookBoxed ? Clip.hardEdge : Clip.none,
                            itemCount: upcoming.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: Space.m),
                            itemBuilder: (context, i) => SizedBox(
                              width: phone ? page.maxWidth * .8 : 300,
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
                    separatorBuilder: (_, _) => const SizedBox(width: Space.m),
                    itemBuilder: (context, i) {
                      final p = people[i];
                      final ar =
                          Localizations.localeOf(context).languageCode == 'ar';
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
                              const SizedBox(height: 12),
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
          );
        },
      ),
    );
  }
}

/// Accent tones that give each tile its own colour, all in the palette.
const _accents = [
  Palette.gold,
  Color(0xFF93BFA8), // sage
  Color(0xFFE3A774), // sand
  Color(0xFF8FB8D0), // desert sky
  Color(0xFFD99A9A), // dune rose
  Color(0xFFB9C98A), // acacia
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
                  ? text.titleLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    )
                  : text.headlineSmall,
            ),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(foregroundColor: Palette.link),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  action!,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? PhosphorIconsBold.arrowLeft
                      : PhosphorIconsBold.arrowRight,
                  size: 16,
                ),
              ],
            ),
          ),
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
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Palette.stroke),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  accent.withValues(alpha: .16),
                  Palette.surface,
                ),
                Palette.surface,
              ],
            ),
            boxShadow: Elevation.card,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconBadge(icon, color: accent, size: 40),
                const Spacer(),
                CountUp(
                  value,
                  style: TextStyle(
                    fontFamily: Fonts.serif,
                    fontSize: 38,
                    fontWeight: FontWeight.w500,
                    height: 1,
                    color: Color.lerp(accent, Palette.text, .35),
                    fontFeatures: const [FontFeature.liningFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: text.bodyMedium?.copyWith(
                      color: Palette.muted,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? PhosphorIconsLight.arrowLeft
                      : PhosphorIconsLight.arrowRight,
                  size: 16,
                  color: accent.withValues(alpha: .8),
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
    final color = categoryColor(category);
    final ongoing = !a.start.isAfter(now);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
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
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(
                color: first ? color.withValues(alpha: .6) : Palette.stroke,
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    color.withValues(alpha: first ? .22 : .10),
                    Palette.surface,
                  ),
                  Palette.surfaceLow,
                ],
              ),
              boxShadow: Elevation.card,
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
                      fontFamily: Fonts.serif,
                      fontSize: 30,
                      height: 1,
                      color: first ? color : Palette.text,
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
                    const SizedBox(width: Space.s),
                    IconBadge(categoryIcon(category), color: color, size: 34),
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
              if (category != null)
                Pill(
                  label: ar ? category!.nameAr : category!.nameFr,
                  color: color,
                  icon: categoryIcon(category),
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
      child: Container(
        height: compact ? 150 : 178,
        clipBehavior: Clip.antiAlias,
        decoration: boxed(
          context,
          BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Palette.stroke),
            gradient: Elevation.fill,
            boxShadow: Elevation.card,
          ),
        ),
        child: Stack(
          children: [
            // Large faint icon bleeding off the corner, Uber Eats style.
            PositionedDirectional(
              end: -18,
              bottom: -22,
              child: Icon(
                icon,
                size: compact ? 110 : 130,
                color: accent.withValues(alpha: .09),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(compact ? 16 : Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: compact ? 44 : 52,
                    height: compact ? 44 : 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.lerp(accent, Colors.white, .25)!,
                          accent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: .35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      color: Palette.night,
                      size: compact ? 24 : 28,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (compact ? text.titleMedium : text.titleLarge)
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: text.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

/// Welcome banner: greeting in both languages, live time, date, and the
/// sun's course over a sky tinted by the hour.
class _HeroBanner extends ConsumerWidget {
  const _HeroBanner({required this.greeting, required this.now});

  final String greeting;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final locale = ar ? 'ar' : 'fr';
    final light = daylightAt(now);
    final hhmm = latinDigits(DateFormat.Hm(locale).format(now));
    final date = withHijri(
      latinDigits(DateFormat.yMMMMEEEEd(locale).format(now)),
      ref.watch(hijriTodayProvider),
      ar: ar,
    );
    final otherGreeting = ar
        ? (now.hour < 13 ? 'Bonjour' : 'Bonsoir')
        : (now.hour < 13 ? 'صباح الخير' : 'مساء الخير');

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 760;
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Palette.gold.withValues(alpha: .28)),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                Palette.surfaceLow,
                Color.lerp(Palette.surfaceTop, light.glow, .35)!,
              ],
            ),
            boxShadow: Elevation.lifted,
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: StarLattice(cell: 40, color: Color(0x0ED4B25A)),
              ),
              // The crest, large and faint, as a watermark.
              PositionedDirectional(
                end: wide ? 220 : -60,
                top: wide ? -70 : -40,
                child: Opacity(
                  opacity: .07,
                  child: BrandMark(size: wide ? 380 : 260),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(wide ? Space.xl : Space.l),
                child: Flex(
                  direction: wide ? Axis.horizontal : Axis.vertical,
                  crossAxisAlignment: wide
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: wide ? 3 : 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Consumer(
                            builder: (context, ref, _) => SectionLabel(
                              ref.watch(settingsProvider).ministry(ar),
                              color: Palette.gold,
                            ),
                          ),
                          const SizedBox(height: Space.s),
                          Text(
                            greeting,
                            style: wide
                                ? text.displayMedium
                                : text.headlineMedium,
                          ),
                          const SizedBox(height: Space.xs),
                          Text(
                            otherGreeting,
                            textDirection: ar
                                ? TextDirection.ltr
                                : TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: ar ? Fonts.serif : Fonts.arabic,
                              fontSize: 21,
                              color: Palette.gold.withValues(alpha: .85),
                            ),
                          ),
                          SizedBox(height: wide ? Space.m : Space.s),
                          const OrnamentDivider(width: 140),
                          const SizedBox(height: Space.m),
                          const MinisterAvailability(large: true),
                          if (wide) ...[
                            const SizedBox(height: Space.m),
                            Text(
                              l.homeSubtitle,
                              style: text.bodyMedium?.copyWith(
                                color: Palette.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (wide)
                      const SizedBox(width: Space.xl)
                    else
                      const SizedBox(height: Space.l),
                    if (wide)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SunArc(
                            time: now,
                            semanticLabel: l.sunArcLabel(hhmm),
                            width: 260,
                          ),
                          const SizedBox(height: Space.s),
                          Text(hhmm, style: _clock(56)),
                          const SizedBox(height: Space.xs),
                          Text(
                            date[0].toUpperCase() + date.substring(1),
                            style: text.bodyMedium?.copyWith(
                              color: Palette.muted,
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(hhmm, style: _clock(44)),
                                const SizedBox(height: 4),
                                Text(
                                  date[0].toUpperCase() + date.substring(1),
                                  style: text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          SunArc(
                            time: now,
                            semanticLabel: l.sunArcLabel(hhmm),
                            width: 120,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              // Notifications, where every other page has them.
              const PositionedDirectional(
                top: Space.m,
                end: Space.m,
                child: NoticeBell(),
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
          const NoticeBell(),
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
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFFEFD488), Palette.gold],
              ),
            ),
            child: const Icon(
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
        const style = TextStyle(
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
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: Palette.line,
                ),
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
                          style: const TextStyle(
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
