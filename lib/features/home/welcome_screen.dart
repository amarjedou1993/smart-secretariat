import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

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

final _peopleProvider = StreamProvider<List<Person>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchPeople(),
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
    final people = ref.watch(_peopleProvider).value ?? const <Person>[];
    final categories =
        ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final accounts = ref.watch(_accountsProvider).value ?? const <Account>[];
    final isAdmin = user?.role == Role.superAdmin;
    final canManage = user?.role.canManageDirectory ?? false;
    final greeting = now.hour < 13 ? l.goodMorning : l.goodEvening;
    final firstName = (user?.displayName ?? '').split(' ').first;

    final stats = [
      if (todayCount != null)
        (Icons.calendar_month_outlined, todayCount, l.statAppointmentsToday),
      if (waitingCount != null)
        (Icons.chair_outlined, waitingCount, l.statWaiting),
      (Icons.people_outline, people.length, l.statPeople),
      if (todayCount == null)
        (Icons.category_outlined, categories.length, l.statCategories),
      if (isAdmin && todayCount == null)
        (Icons.verified_user_outlined, accounts.length, l.statAccounts),
    ];
    final quick = [
      if (role?.seesAgenda ?? false)
        (
          Icons.calendar_month_outlined,
          l.navAgenda,
          l.quickAgendaBody,
          '/agenda',
        ),
      if (role?.seesVisitors ?? false)
        (Icons.chair_outlined, l.navVisitors, l.quickVisitorsBody, '/visitors'),
      if (role?.canSummon ?? false)
        (Icons.campaign_outlined, l.navSummons, l.quickSummonsBody, '/summons'),
      (
        Icons.people_outline,
        l.navDirectory,
        l.quickDirectoryBody,
        '/directory',
      ),
      if (canManage)
        (
          Icons.edit_note_outlined,
          l.navManageDirectory,
          l.quickManageBody,
          '/admin/directory',
        ),
      if (isAdmin)
        (
          Icons.admin_panel_settings_outlined,
          l.navAccounts,
          l.quickAccountsBody,
          '/admin/accounts',
        ),
    ];

    return AppShell(
      location: '/',
      title: '$greeting, $firstName',
      showHeader: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Reveal(
              child: _HeroBanner(greeting: '$greeting, $firstName', now: now),
            ),
            const SizedBox(height: Space.l),
            LayoutBuilder(
              builder: (context, box) {
                final cols = box.maxWidth >= 900 ? stats.length : 2;
                final w = (box.maxWidth - Space.m * (cols - 1)) / cols;
                return Wrap(
                  spacing: Space.m,
                  runSpacing: Space.m,
                  children: [
                    for (final s in stats)
                      SizedBox(
                        width: w,
                        child: _StatTile(icon: s.$1, value: s.$2, label: s.$3),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: Space.xl),
            SectionLabel(l.quickAccess, color: Palette.gold),
            const SizedBox(height: Space.m),
            LayoutBuilder(
              builder: (context, box) {
                final cols = box.maxWidth >= 900
                    ? 3
                    : (box.maxWidth >= 560 ? 2 : 1);
                final w = (box.maxWidth - Space.m * (cols - 1)) / cols;
                return Wrap(
                  spacing: Space.m,
                  runSpacing: Space.m,
                  children: [
                    for (final q in quick)
                      SizedBox(
                        width: w,
                        child: Reveal(
                          index: 5 + quick.indexOf(q),
                          child: _QuickCard(
                            icon: q.$1,
                            title: q.$2,
                            body: q.$3,
                            onTap: () => context.go(q.$4),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: Space.xl),
            Row(
              children: [
                Expanded(
                  child: SectionLabel(l.recentlyAdded, color: Palette.gold),
                ),
                TextButton(
                  onPressed: () => context.go('/directory'),
                  child: Text(
                    l.seeAll,
                    style: const TextStyle(color: Palette.gold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: people.length,
                separatorBuilder: (_, _) => const SizedBox(width: Space.l),
                itemBuilder: (context, i) {
                  final p = people[i];
                  final ar =
                      Localizations.localeOf(context).languageCode == 'ar';
                  return SizedBox(
                    width: 120,
                    child: Column(
                      children: [
                        GoldAvatar(
                          initials: p.initials,
                          size: 84,
                          photo: photoProvider(p.photoUrl),
                        ),
                        const SizedBox(height: Space.s),
                        Text(
                          p.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium,
                        ),
                        Text(
                          ar ? p.titleAr : p.titleFr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final badge = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Palette.selected,
        border: Border.all(color: Palette.cardBorder),
      ),
      child: Icon(icon, color: Palette.gold, size: 22),
    );
    final figures = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          style: const TextStyle(
            fontFamily: Fonts.sans,
            fontSize: 34,
            fontWeight: FontWeight.w200,
            height: 1,
            color: Palette.text,
            fontFeatures: [FontFeature.liningFigures()],
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: text.bodySmall, maxLines: 2),
      ],
    );
    return GlassCard(
      padding: const EdgeInsets.all(Space.l),
      child: LayoutBuilder(
        builder: (context, box) => box.maxWidth < 200
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  badge,
                  const SizedBox(height: Space.m),
                  figures,
                ],
              )
            : Row(
                children: [
                  badge,
                  const SizedBox(width: Space.m),
                  Expanded(child: figures),
                ],
              ),
      ),
    );
  }
}

class _QuickCard extends StatefulWidget {
  const _QuickCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  State<_QuickCard> createState() => _QuickCardState();
}

class _QuickCardState extends State<_QuickCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 180),
        offset: Offset(0, _hover ? -.02 : 0),
        child: Semantics(
          button: true,
          label: widget.title,
          child: GestureDetector(
            onTap: widget.onTap,
            child: GlassCard(
              highlight: _hover,
              padding: const EdgeInsets.all(Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(widget.icon, color: Palette.gold, size: 28),
                      const Spacer(),
                      Icon(
                        Icons.arrow_forward,
                        color: _hover ? Palette.gold : Palette.muted,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  Text(widget.title, style: text.headlineSmall),
                  const SizedBox(height: Space.xs),
                  Text(widget.body, style: text.bodySmall, maxLines: 2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Welcome banner: greeting in both languages, live time, date, and the
/// sun's course over a sky tinted by the hour.
class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.greeting, required this.now});

  final String greeting;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final locale = ar ? 'ar' : 'fr';
    final light = daylightAt(now);
    final hhmm = latinDigits(DateFormat.Hm(locale).format(now));
    final date = latinDigits(DateFormat.yMMMMEEEEd(locale).format(now));
    final otherGreeting = ar
        ? (now.hour < 13 ? 'Bonjour' : 'Bonsoir')
        : (now.hour < 13 ? 'صباح الخير' : 'مساء الخير');

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 760;
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Palette.cardBorder),
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [
                const Color(0x22000000),
                Color.lerp(
                  light.glow,
                  Palette.gold,
                  .15,
                )!.withValues(alpha: .35),
              ],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: StarLattice(cell: 40, color: Color(0x10D4B25A)),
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
                          SectionLabel(l.ministryName, color: Palette.gold),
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
                              fontSize: 20,
                              color: Palette.gold.withValues(alpha: .85),
                            ),
                          ),
                          const SizedBox(height: Space.m),
                          const OrnamentDivider(width: 140),
                          const SizedBox(height: Space.m),
                          Text(
                            l.homeSubtitle,
                            style: text.bodyMedium?.copyWith(
                              color: Palette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (wide)
                      const SizedBox(width: Space.xl)
                    else
                      const SizedBox(height: Space.l),
                    Column(
                      crossAxisAlignment: wide
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SunArc(
                          time: now,
                          semanticLabel: l.sunArcLabel(hhmm),
                          width: wide ? 260 : 200,
                        ),
                        const SizedBox(height: Space.s),
                        Text(
                          hhmm,
                          style: const TextStyle(
                            fontFamily: Fonts.sans,
                            fontSize: 56,
                            fontWeight: FontWeight.w200,
                            height: 1,
                            color: Palette.text,
                            fontFeatures: [
                              FontFeature.liningFigures(),
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        const SizedBox(height: Space.xs),
                        Text(
                          date[0].toUpperCase() + date.substring(1),
                          style: text.bodyMedium?.copyWith(
                            color: Palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
