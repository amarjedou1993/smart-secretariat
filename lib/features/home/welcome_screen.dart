import 'dart:math' as math;

import '../../core/greeting.dart';
import '../../core/office_text.dart';

import 'principal_home.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_icons.dart';

import '../../app/admin.dart';
import '../../app/folders.dart';
import '../../app/protocol.dart';
import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../core/photo.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../core/widgets/modal.dart' show isPhoneWidth, isRoomyScreen;
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_home.dart';
import '../reception/reception_ui.dart';
import '../agenda/agenda_screen.dart' show showAppointmentDetails;
import '../staff/my_space_screen.dart';
import '../../app/staff.dart';
import '../../app/summons.dart';
import '../reception/availability.dart';

final _peopleProvider = StreamProvider<List<Person>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchPeople(),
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
    // The minister is addressed by title, everyone else by name.
    final firstName = switch (user?.role) {
      Role.minister => l.ministerAddress,
      Role.secretaryGeneral => l.sgAddress,
      _ => user?.displayName ?? '',
    };

    final off = ref.watch(modulesOffProvider);
    bool shown(String path) => !off.contains(AppModule.ofPath(path));
    final stats = [
      if (todayCount != null)
        (
          AppIconsFill.calendarBlank,
          todayCount,
          l.statAppointmentsToday,
          '/agenda',
        ),
      if (waitingCount != null)
        (AppIconsFill.armchair, waitingCount, l.statWaiting, '/visitors'),
      if (role?.handlesAudiences ?? false)
        (
          AppIconsFill.handWaving,
          ref.watch(pendingAudiencesProvider).length,
          l.statPendingAudiences,
          '/audiences',
        ),
      if (role?.handlesAudiences ?? false)
        (
          AppIconsFill.signature,
          ref.watch(waitingFoldersProvider).length,
          l.homeToSign,
          '/folders',
        ),
      if (role?.handlesAudiences ?? false)
        (
          AppIconsFill.clipboardText,
          (ref.watch(instructionsProvider).value ?? const [])
              .where((i) => i.isOpen)
              .length,
          l.statOpenInstructions,
          '/instructions',
        ),
      if (!(role?.handlesAudiences ?? false) || todayCount == null)
        (AppIconsFill.usersThree, people.length, l.statPeople, '/directory'),
      if (todayCount == null)
        (
          AppIconsFill.squaresFour,
          categories.length,
          l.statCategories,
          canManage ? '/admin/directory' : '/directory',
        ),
      if (isAdmin && todayCount == null)
        (
          AppIconsFill.shieldStar,
          accounts.length,
          l.statAccounts,
          '/admin/accounts',
        ),
    ].where((x) => shown(x.$4)).toList();
    final quick = [
      if (role?.seesAgenda ?? false)
        (AppIconsFill.calendarBlank, l.navAgenda, l.quickAgendaBody, '/agenda'),
      if (role?.seesVisitors ?? false)
        (
          AppIconsFill.armchair,
          l.navVisitors,
          l.quickVisitorsBody,
          '/visitors',
        ),
      if (role?.canSummon ?? false)
        (
          AppIconsFill.megaphoneSimple,
          l.navSummons,
          l.quickSummonsBody(headOf(l, ref.watch(officeProvider))),
          '/summons',
        ),
      if (role?.handlesAudiences ?? false)
        (
          AppIconsFill.handWaving,
          l.navAudiences,
          l.quickAudiencesBody,
          '/audiences',
        ),
      if (role?.handlesAudiences ?? false)
        (AppIconsFill.signature, l.navFolders, l.foldersSubtitle, '/folders'),
      if (role?.handlesAudiences ?? false)
        (
          AppIconsFill.usersFour,
          l.navMeetings,
          l.meetingsSubtitle,
          '/meetings',
        ),
      if (role?.handlesAudiences ?? false)
        (
          AppIconsFill.clipboardText,
          l.navInstructions,
          l.quickInstructionsBody(headOf(l, ref.watch(officeProvider))),
          '/instructions',
        ),
      (
        AppIconsFill.usersThree,
        l.navDirectory,
        l.quickDirectoryBody,
        '/directory',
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
          final tileGap = MediaQuery.sizeOf(context).width < 1000 ? 14.0 : 12.0;
          return PageListView(
            padding: EdgeInsets.only(bottom: pageEndPadding(context)),
            children: [
              if (phone) ...[
                PhoneHomeTop(
                  greeting: greeting,
                  name: firstName,
                  now: now,
                  initials: user?.initials ?? '',
                  plain: isAdmin,
                ),
                const SizedBox(height: 20),
              ] else ...[
                _HeroBanner(
                  greeting: '$greeting$comma $firstName',
                  now: now,
                  subtitle: isAdmin ? l.adminHomeSubtitle : null,
                ),
                SizedBox(
                  height: !isAdmin
                      ? 24
                      : isRoomyScreen(context)
                      ? 22.3
                      : 25.8,
                ),
              ],
              if (isAdmin)
                const AdminOverview()
              else ...[
                // Phones: today's programme, then one coloured box per
                // subject (Amar's pick, 22 Dec).
                if (phone) ...[
                  if (upcoming != null) ...[
                    _ProgrammeBox(
                      items: upcoming,
                      now: now,
                      canEdit: role?.canManageAgenda ?? false,
                    ),
                    const Padding(padding: EdgeInsets.only(top: 10)),
                  ],
                  ToneTileRow(
                    tiles: [
                      for (final s in stats)
                        if (_firstTiles.contains(s.$4))
                          _phoneTile(context, ref, s),
                    ],
                  ),
                  if (stats.any((s) => s.$4 == '/instructions')) ...[
                    const Padding(padding: EdgeInsets.only(top: 14)),
                    const _InstructionsBox(),
                  ],
                  if (stats.any((s) => _isOtherTile(s.$4))) ...[
                    const Padding(padding: EdgeInsets.only(top: 14)),
                    ToneTileRow(
                      tiles: [
                        for (final s in stats)
                          if (_isOtherTile(s.$4)) _phoneTile(context, ref, s),
                        if ((role?.canSummon ?? false) && shown('/summons'))
                          _phoneTile(context, ref, (
                            AppIconsFill.megaphoneSimple,
                            (ref.watch(officeSummonsProvider).value ?? const [])
                                .where((s) => s.isOpen)
                                .length,
                            l.navSummons,
                            '/summons',
                          )),
                      ],
                    ),
                  ],
                ] else
                  // One row when each tile keeps its label whole; on a portrait
                  // tablet, two balanced rows (3 + 2) instead of broken words.
                  // Mockup: the figures sit together in one box.
                  Column(
                    children: [
                      for (final row in _statRows(
                        stats.length,
                        page.maxWidth >= 760 ? stats.length : 3,
                      )) ...[
                        if (row.first > 0)
                          Padding(padding: EdgeInsets.only(top: tileGap)),
                        Row(
                          children: [
                            for (final i in row) ...[
                              if (i != row.first)
                                Padding(
                                  padding: EdgeInsets.only(left: tileGap),
                                ),
                              Expanded(
                                child: _StatTile(
                                  icon: stats[i].$1,
                                  value: stats[i].$2,
                                  label: stats[i].$3,
                                  tone: toneOfPage(stats[i].$4),
                                  onTap: () => context.go(stats[i].$4),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                if (upcoming != null && !phone) ...[
                  SizedBox(height: sectionGap(context, Space.xl2)),
                  BoxSection(
                    heading: _SectionTitle(
                      title: l.upNext,
                      tone: BoxTone.agenda,
                      icon: AppIconsFill.calendarBlank,
                      action: l.seeAll,
                      onAction: () => context.go('/agenda'),
                    ),
                    child: upcoming.isEmpty
                        ? EmptyState(
                            roomy: true,
                            icon: AppIcons.sunHorizon,
                            message: l.noMoreToday,
                          )
                        : LayoutBuilder(
                            builder: (context, list) => SizedBox(
                              // The text rows grow with the system text size.
                              height:
                                  106 +
                                  arabicWide(context, 4.7, 4.6) +
                                  MediaQuery.textScalerOf(context).scale(61),
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                clipBehavior: lookBoxed
                                    ? Clip.hardEdge
                                    : Clip.none,
                                itemCount: upcoming.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: Space.sm),
                                itemBuilder: (context, i) => SizedBox(
                                  // Wide: three cards share the row, as in the
                                  // mockup; more scroll sideways.
                                  width: phone
                                      ? page.maxWidth * .8
                                      : math.max(
                                          250,
                                          (list.maxWidth - 2 * Space.sm) / 3,
                                        ),
                                  child: _UpcomingCard(
                                    appointment: upcoming[i],
                                    category: catMap[upcoming[i].categoryId],
                                    now: now,
                                    // That appointment, not the whole agenda.
                                    onTap: () => showAppointmentDetails(
                                      context,
                                      upcoming[i],
                                      canEdit: role?.canManageAgenda ?? false,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
                if (!phone) ...[
                  SizedBox(height: sectionGap(context, Space.xl2)),
                  BoxSection(
                    heading: _SectionTitle(
                      title: l.quickAccess,
                      tone: BoxTone.past,
                      icon: AppIconsFill.squaresFour,
                    ),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final cols = MediaQuery.sizeOf(context).width >= 1700
                            ? 4
                            : ((box.maxWidth + 10) / 290).floor().clamp(1, 9);
                        Widget card(int i) => _QuickCard(
                          icon: quick[i].$1,
                          title: quick[i].$2,
                          body: quick[i].$3,
                          tone: toneOfPage(quick[i].$4),
                          onTap: () => context.go(quick[i].$4),
                        );
                        // The cards of a row are as tall as its longest.
                        return Column(
                          spacing: 10,
                          children: [
                            for (var r = 0; r < quick.length; r += cols)
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: 10,
                                  children: [
                                    for (var i = r; i < r + cols; i++)
                                      Expanded(
                                        child: i < quick.length
                                            ? card(i)
                                            : const SizedBox.shrink(),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Accent tones that give each tile its own colour, all in the palette.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.action,
    this.onAction,
    this.tone,
    this.icon,
    this.quiet = false,
  });

  /// The link is a plain figure without an arrow, as « 6 rendez-vous ».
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
            ? Bleed(
                vertical: isPhoneWidth(context) ? 4 : 0,
                end: Space.xs,
                child: TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: Palette.link,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                    textStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: isPhoneWidth(context) ? 14 : null,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: Text(action!),
                ),
              )
            : Bleed(
                vertical: isPhoneWidth(context) ? 0 : 6,
                end: isPhoneWidth(context) ? 0 : 8,
                child: Seat(
                  upright: 1.2,
                  child: LinkButton(label: action!, onPressed: onAction),
                ),
              ),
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
    required this.tone,
    required this.onTap,
  });

  final IconData icon;
  final int value;
  final String label;
  final BoxTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: '$value $label',
      child: Container(
        padding: const EdgeInsets.fromLTRB(19, 18, 19, 16),
        decoration: boxed(
          context,
          BoxDecoration(
            // White tile: the subject's colour on its icon and name.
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
                ToneIcon(icon, tone, size: 32),
                const Spacer(),
                Seat(
                  upright: 1.4,
                  child: Text(
                    '$value',
                    style: TextStyle(
                      fontFamily: Fonts.serif,
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.8,
                      height: 1,
                      color: Palette.text,
                      fontFeatures: const [FontFeature.liningFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Room for two lines in every tile, so a long label never
                // makes one tile taller than its neighbours.
                Expanded(
                  child: Container(
                    margin: const EdgeInsetsDirectional.only(end: 8),
                    height: MediaQuery.textScalerOf(context).scale(36),
                    child: Align(
                      alignment: AlignmentDirectional.bottomStart,
                      child: Text(
                        label,
                        style: text.bodyMedium?.copyWith(
                          color: tone.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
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
                      ? AppIcons.caretLeft
                      : AppIcons.caretRight,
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
    required this.onTap,
  });

  final Appointment appointment;
  final VisitorCategory? category;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final a = appointment;
    final ongoing = !a.start.isAfter(now);
    return Pressable(
      onTap: onTap,
      semanticLabel: a.visitorName,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 17),
        decoration: boxed(
          context,
          BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            color: Palette.card,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 30),
              child: Row(
                children: [
                  Seat(
                    upright: 1.5,
                    big: .9,
                    child: Text(
                      hm(context, a.start),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontFamily: Fonts.title,
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.56,
                        height: 1,
                        color: ongoing ? BoxTone.agenda.ink : Palette.text,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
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
                      child: Seat(
                        upright: -.7,
                        child: Text(
                          '\u2066${duration(l, Duration(minutes: a.minutes))}\u2069',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Spacer(),
            NameText(
              a.visitorName,
              style: text.titleLarge?.copyWith(height: readLine(context)),
            ),
            const Padding(padding: EdgeInsets.only(top: 2)),
            Text(
              a.organisation ?? a.subject ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(fontSize: 14),
            ),
            const Padding(padding: EdgeInsets.only(top: 14)),
            Row(
              children: [
                if (category != null || !a.kind.isVisit)
                  Flexible(
                    child: AppointmentPill(appointment: a, category: category),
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
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.tone,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final BoxTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: title,
      // Ivoire: a calm row tile, the colour only in its small square.
      child: Container(
        padding: EdgeInsets.fromLTRB(
          17,
          17,
          17,
          isRoomyScreen(context) ? 16.1 : 15.5,
        ),
        decoration: cardDecoration(context, tile: true),
        child: Row(
          children: [
            ToneIcon(icon, tone, size: 40, iconSize: 20),
            const Padding(padding: EdgeInsets.only(left: 14)),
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
                  const Padding(padding: EdgeInsets.only(top: 1.5)),
                  Text(
                    body,
                    style: text.bodySmall?.copyWith(
                      height: isArabic(context)
                          ? smallLine(context)
                          : isRoomyScreen(context)
                          ? 1.66
                          : 1.69,
                    ),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Padding(padding: EdgeInsetsDirectional.only(end: 14)),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? AppIcons.caretLeft
                  : AppIcons.caretRight,
              size: 18,
              color: Palette.text,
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
        final wide = box.maxWidth >= 700;
        final upright = MediaQuery.sizeOf(context).width < 1000;
        final words = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // The super-admin works for the whole office: no day, no clock.
            if (subtitle == null) ...[
              if (upright) const Padding(padding: EdgeInsets.only(top: 2.5)),
              Text(
                date[0].toUpperCase() + date.substring(1),
                style: text.bodyMedium?.copyWith(
                  color: Palette.muted,
                  fontSize: 15,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Padding(padding: EdgeInsets.only(top: upright ? 8 : 9.5)),
            ],
            Text(
              greeting,
              style: pageTitle(
                context,
                (wide ? text.displaySmall : text.headlineMedium)?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: ar ? 1.37 : null,
                  fontSize: !upright || !wide
                      ? null
                      : subtitle == null
                      ? 40
                      : 28,
                ),
              ),
            ),
            Padding(padding: EdgeInsets.only(top: subtitle != null ? 5.5 : 14)),
            if (subtitle != null)
              Text(
                subtitle!,
                style: text.bodyMedium?.copyWith(
                  color: Palette.muted,
                  fontSize: 15,
                  height: 1.3,
                ),
              )
            else
              const MinisterAvailability(large: true),
          ],
        );
        return Padding(
          padding: EdgeInsets.only(
            top: subtitle != null
                ? 2
                : upright
                ? 0
                : Space.xl2,
            bottom: subtitle != null && !upright ? 4 : 0,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: words),
              const SizedBox(width: Space.l),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // In the middle of the title and its line of help.
                  if (subtitle != null)
                    const Padding(padding: EdgeInsets.only(top: 8)),
                  Bleed(
                    vertical: subtitle != null
                        ? 0
                        : upright
                        ? 2
                        : 4,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const HeaderTools(),
                        if (upright && subtitle == null) ...[
                          const SizedBox(width: Space.s),
                          const UserDot(),
                        ],
                      ],
                    ),
                  ),
                  if (wide && subtitle == null) ...[
                    Padding(padding: EdgeInsets.only(top: upright ? 18 : 20)),
                    Text(hhmm, style: _clock(48)),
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
  fontFamily: Fonts.title,
  fontSize: size,
  fontWeight: FontWeight.w300,
  letterSpacing: -.081 * size,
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
    this.plain = false,
  });

  /// The super-admin works for the whole office: no day, no presence, no
  /// portrait above the greeting.
  final bool plain;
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
      fontSize: 26,
      height: plain && rtl ? 1.45 : 1.15,
      fontWeight: FontWeight.w700,
      letterSpacing: rtl ? null : -.23,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: plain
                  ? const SizedBox.shrink()
                  : const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: MinisterAvailability(head: true),
                    ),
            ),
            const SizedBox(width: Space.s),
            const HeaderTools(),
            if (!plain) ...[const SizedBox(width: Space.s), const UserDot()],
          ],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            Space.xs,
            plain ? 10 : 12 + arabicAir(context, 2.3),
            Space.xs,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!plain)
                Text(
                  date,
                  style: text.labelMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                    color: Palette.muted,
                  ),
                ),
              // One line whenever it fits.
              Text(
                name.isEmpty
                    ? greeting
                    : '$greeting${rtl ? '،' : ','} ${isolate(name)}',
                style: big,
              ),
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
  final small = Theme.of(context).textTheme.bodyMedium
      ?.copyWith(color: Palette.muted, height: 1.4);
  void open() => context.go(path);
  switch (path) {
    case '/visitors':
      final waiting = ref.watch(waitingVisitsProvider);
      return ToneTile(
        label: l.navVisitorsShort,
        tone: BoxTone.waiting,
        icon: icon,
        value: '$value',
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
        value: '$value',
        // The ring is the share of urgent folders.
        side: _Ring(
          part: value == 0 ? 0 : urgent / value,
          color: BoxTone.folders.fill,
        ),
        detail: Text(l.homeUrgentOf(urgent), style: small),
        onTap: open,
      );
    case '/audiences':
      final urgent = ref
          .watch(pendingAudiencesProvider)
          .where((r) => r.urgent)
          .length;
      return ToneTile(
        label: l.navAudiences,
        tone: BoxTone.people,
        icon: icon,
        value: '$value',
        detail: Text(
          urgent > 0 ? l.homeUrgentOf(urgent) : l.statPendingAudiences,
          style: small,
        ),
        onTap: open,
      );
    case '/summons':
      return ToneTile(
        label: label,
        tone: BoxTone.progress,
        icon: icon,
        value: '$value',
        detail: Text(l.openSummons, style: small),
        onTap: open,
      );
    default:
      return ToneTile(
        label: label,
        tone: BoxTone.progress,
        icon: icon,
        value: '$value',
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
    child: Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SizedBox(
        height: 34,
        child: Stack(
          children: [
            for (final (i, v) in visits.indexed)
              PositionedDirectional(
                start: i * 29.0,
                // Each face cut out of the one before by a white ring.
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Palette.card,
                  ),
                  child: GoldAvatar(
                    initials: initialsOf(v.visitorName),
                    size: 30,
                    letters: 11.5,
                    photo: photoProvider(v.photo),
                  ),
                ),
              ),
          ],
        ),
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
      dimension: 44,
      child: Padding(
        padding: const EdgeInsets.all(Space.xs),
        child: CircularProgressIndicator(
          value: part,
          strokeWidth: 6,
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
    final cats = ref.watch(visitorCategoryMapProvider);
    final shown = items.take(3).toList();
    return BoxSection(
      rows: true,
      tallHeading: true,
      heading: _SectionTitle(
        title: l.upNext,
        tone: BoxTone.agenda,
        icon: AppIconsFill.calendarBlank,
        quiet: true,
        action: l.homeAppointments(items.length),
        onAction: () => context.go('/agenda'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shown.isEmpty)
            EmptyState(
              roomy: true,
              icon: AppIcons.sunHorizon,
              message: l.noMoreToday,
            ),
          for (final (i, a) in shown.indexed)
            GroupedItem(
              index: i,
              indent: 25,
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
        padding: EdgeInsets.fromLTRB(
          11,
          13,
          11,
          isPhoneWidth(context) ? 13.33 : 13,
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
              const Padding(padding: EdgeInsetsDirectional.only(end: 17)),
              // The web's own fill of that colour, a little lighter than its ink.
              Container(
                width: isPhoneWidth(context) ? 3 : 4,
                decoration: BoxDecoration(
                  color: appointmentFill(a, category),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: EdgeInsetsDirectional.only(
                  end: isPhoneWidth(context) ? 14 : 13,
                ),
              ),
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
          padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 17),
          decoration: cardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ToneTitle(
                label: l.navInstructions,
                tone: BoxTone.instructions,
                icon: AppIconsFill.clipboardText,
                small: true,
              ),
              const SizedBox(height: Space.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: '$done',
                            style: text.displaySmall?.copyWith(
                              fontSize: 30,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              color: Palette.text,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            children: [
                              TextSpan(
                                text: ' ${l.homeDoneOf(all.length)}',
                                style: text.bodyMedium?.copyWith(
                                  fontSize: isPhoneWidth(context) ? 13 : null,
                                  fontWeight: FontWeight.w600,
                                  color: Palette.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          l.homeInsDetail(late, validate),
                          style: text.bodyMedium?.copyWith(
                            color: Palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  // The figures beside it say the same in words.
                  ExcludeSemantics(
                    child: SizedBox(
                      width: 104,
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final (name, ok, due) in days)
                                Expanded(
                                  child: Column(
                                    children: [
                                      // The track keeps its height with nothing due.
                                      SizedBox(
                                        height: 44,
                                        child: Align(
                                          alignment: Alignment.bottomCenter,
                                          child: Container(
                                            width: 11,
                                            height: due == 0
                                                ? 4
                                                : 44.0 * due / top,
                                            clipBehavior: Clip.antiAlias,
                                            alignment: Alignment.bottomCenter,
                                            decoration: BoxDecoration(
                                              color: color.withValues(
                                                alpha: .28,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(5),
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
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.only(top: 5),
                                      ),
                                      Text(
                                        name,
                                        style: text.labelSmall?.copyWith(
                                          letterSpacing: 0,
                                          height: readLine(context),
                                          fontWeight: FontWeight.w500,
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
