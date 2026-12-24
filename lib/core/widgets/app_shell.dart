import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/office_board.dart';
import '../../app/speeches.dart' show entrustedPagesProvider;
import '../../app/admin.dart';
import '../../app/calls.dart' show canPlaceCalls;
import '../../app/folders.dart' show foldersProvider, myFoldersProvider;
import '../../app/meetings.dart' show meetingsProvider, myMeetingsProvider;
import '../../app/nav_counts.dart';
import '../../app/providers.dart';
import '../../app/theme_mode.dart';
import '../../app/reception.dart'
    show minuteProvider, todayVisitsProvider, todayAgendaProvider;
import '../../app/staff.dart'
    show
        audiencesProvider,
        myAudiencesProvider,
        instructionsProvider,
        myInstructionsProvider,
        staffPeopleProvider;
import '../../app/summons.dart' show todaySummonsProvider;
import '../../data/models.dart';
import '../../features/notifications/notification_center.dart' show NoticeBell;
import '../../features/reception/reception_ui.dart' show RoundIconButton;
import '../../features/search/command_palette.dart'
    show SearchLauncher, showCommandPalette;
import '../../features/spoken/button.dart';
import '../../l10n/app_localizations.dart';
import '../frame_meter.dart';
import '../nav_history.dart';
import '../theme/daylight.dart';
import '../theme/app_icons.dart';
import '../theme/tokens.dart';
import 'animated_items.dart';
import 'app_menu.dart';
import 'modal.dart';
import 'office_switch.dart';
import 'ornaments.dart';
import 'ui.dart';

/// The sections of the sidebar, in order.
enum NavGroup { today, cabinet, follow, resources, admin }

String navGroupName(AppLocalizations l, NavGroup g) => switch (g) {
  NavGroup.today => l.navGroupToday,
  NavGroup.cabinet => l.navGroupCabinet,
  NavGroup.follow => l.navGroupFollow,
  NavGroup.resources => l.navGroupResources,
  NavGroup.admin => l.navGroupAdmin,
};

/// One destination of the main navigation.
class NavDest {
  const NavDest(
    this.path,
    this.icon,
    this.selectedIcon,
    this.label, {
    this.group = NavGroup.today,
    this.short,
  });
  final String path;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final NavGroup group;

  NavDest get ungrouped =>
      NavDest(path, icon, selectedIcon, label, short: short);

  /// A shorter label for the phone tab bar.
  final String? short;
}

/// The pages this role sees, minus switched-off modules. [entrusted]: the
/// pages a member of staff has by permission ([entrustedPagesProvider]).
List<NavDest> navFor(
  AppLocalizations l,
  Role? role, {
  Set<AppModule> off = const {},
  bool simple = false,
  Set<String> entrusted = const {},
}) {
  final quick = simple && (role?.isPrincipal ?? false);
  final pages = [
    for (final d
        in quick ? _navSimple(l, role!, off) : _navAll(l, role, entrusted))
      if (!off.contains(AppModule.ofPath(d.path))) d,
  ];
  // A short menu needs no headings.
  return quick || pages.length > 6
      ? pages
      : [for (final d in pages) d.ungrouped];
}

/// True when this account sees the minister's simple mode: a principal
/// who has not asked for « Tout afficher ».
bool simpleNavOf(WidgetRef ref, Role? role) =>
    (role?.isPrincipal ?? false) && !ref.watch(principalFullNavProvider);

/// The minister's and SG's simple mode: what is happening now, what waits
/// for their decision, whom to call; the rest is the secretariat's work.
List<NavDest> _navSimple(AppLocalizations l, Role role, Set<AppModule> off) => [
  NavDest('/', AppIcons.squaresFour, AppIconsFill.squaresFour, l.navNow),
  NavDest('/decide', AppIcons.tray, AppIconsFill.tray, l.navDecide),
  if (canPlaceCalls(role) && !off.contains(AppModule.calls))
    NavDest('/calls', AppIcons.phone, AppIconsFill.phone, l.navCalls)
  else if (role.canSummon)
    NavDest(
      '/summons',
      AppIcons.megaphoneSimple,
      AppIconsFill.megaphoneSimple,
      l.navSummons,
    ),
  if (role == Role.secretaryGeneral)
    NavDest('/me', AppIcons.userCircle, AppIconsFill.userCircle, l.navMySpace),
  NavDest(
    '/agenda',
    AppIcons.calendarBlank,
    AppIconsFill.calendarBlank,
    l.navAgenda,
    group: NavGroup.cabinet,
  ),
  NavDest(
    '/speeches',
    AppIcons.microphoneStage,
    AppIconsFill.microphoneStage,
    l.navSpeeches,
    group: NavGroup.cabinet,
  ),
  NavDest(
    '/brief',
    AppIcons.sunHorizon,
    AppIconsFill.sunHorizon,
    l.navBrief,
    group: NavGroup.cabinet,
  ),
  NavDest(
    '/directory',
    AppIcons.usersThree,
    AppIconsFill.usersThree,
    l.navDirectory,
    group: NavGroup.resources,
  ),
];

List<NavDest> _navAll(
  AppLocalizations l,
  Role? role,
  Set<String> entrusted,
) => [
  if (role?.onlyMySpace ?? false)
    NavDest('/', AppIcons.userCircle, AppIconsFill.userCircle, l.navMySpace)
  // The front desk lives in the waiting room.
  else if (role != Role.reception)
    NavDest(
      '/',
      AppIcons.squaresFour,
      AppIconsFill.squaresFour,
      (role?.isPrincipal ?? false) ? l.navNow : l.navHome,
    ),
  if (role?.isPrincipal ?? false)
    NavDest('/decide', AppIcons.tray, AppIconsFill.tray, l.navDecide),
  if (role == Role.secretaryGeneral)
    NavDest('/me', AppIcons.userCircle, AppIconsFill.userCircle, l.navMySpace),
  if (role?.handlesAudiences ?? false)
    NavDest('/brief', AppIcons.sunHorizon, AppIconsFill.sunHorizon, l.navBrief),
  if (role?.seesAgenda ?? false)
    NavDest(
      '/agenda',
      AppIcons.calendarBlank,
      AppIconsFill.calendarBlank,
      l.navAgenda,
      group: NavGroup.cabinet,
    ),
  if (entrusted.contains('/programme'))
    NavDest(
      '/programme',
      AppIcons.calendarBlank,
      AppIconsFill.calendarBlank,
      l.navAgenda,
      group: NavGroup.cabinet,
    ),
  if ((role?.canManageAgenda ?? false) || entrusted.contains('/speeches'))
    NavDest(
      '/speeches',
      AppIcons.microphoneStage,
      AppIconsFill.microphoneStage,
      l.navSpeeches,
      group: NavGroup.cabinet,
    ),
  if (role?.seesVisitors ?? false)
    NavDest(
      '/visitors',
      AppIcons.armchair,
      AppIconsFill.armchair,
      l.navVisitors,
      group: NavGroup.cabinet,
      short: l.navVisitorsShort,
    ),
  if (role?.canSummon ?? false)
    NavDest(
      '/summons',
      AppIcons.megaphoneSimple,
      AppIconsFill.megaphoneSimple,
      l.navSummons,
      group: NavGroup.cabinet,
    ),
  if (role?.handlesAudiences ?? false)
    NavDest(
      '/audiences',
      AppIcons.handWaving,
      AppIconsFill.handWaving,
      l.navAudiences,
      group: NavGroup.cabinet,
    ),
  if (role != null && canPlaceCalls(role))
    NavDest(
      '/calls',
      AppIcons.phone,
      AppIconsFill.phone,
      l.navCalls,
      group: NavGroup.cabinet,
    ),
  if (role?.handlesAudiences ?? false)
    NavDest(
      '/folders',
      AppIcons.signature,
      AppIconsFill.signature,
      l.navFolders,
      group: NavGroup.follow,
      short: l.navFoldersShort,
    ),
  if (role?.handlesAudiences ?? false)
    NavDest(
      '/performance',
      AppIcons.chartBar,
      AppIconsFill.chartBar,
      l.navPerformance,
      group: NavGroup.follow,
    ),
  if (role?.handlesAudiences ?? false)
    NavDest(
      '/meetings',
      AppIcons.usersFour,
      AppIconsFill.usersFour,
      l.navMeetings,
      group: NavGroup.follow,
    ),
  if (role?.handlesAudiences ?? false)
    NavDest(
      '/instructions',
      AppIcons.clipboardText,
      AppIconsFill.clipboardText,
      l.navInstructions,
      group: NavGroup.follow,
    ),
  if (role?.seesDirectory ?? true)
    NavDest(
      '/directory',
      AppIcons.usersThree,
      AppIconsFill.usersThree,
      l.navDirectory,
      group: NavGroup.resources,
    ),
  if (role?.canManageDirectory ?? false)
    NavDest(
      '/admin/directory',
      AppIcons.notePencil,
      AppIconsFill.notePencil,
      l.navManageDirectory,
      group: NavGroup.resources,
    ),
  if (role?.canManageDirectory ?? false)
    NavDest(
      '/admin/organs',
      AppIcons.buildings,
      AppIconsFill.buildings,
      l.navOrgans,
      group: NavGroup.resources,
    )
  // The principals read it; their secretariat keeps it.
  else if (role?.handlesAudiences ?? false)
    NavDest(
      '/organs',
      AppIcons.buildings,
      AppIconsFill.buildings,
      l.navOrgans,
      group: NavGroup.resources,
    ),
  // The protocol calendar, read-only, for those who keep the agenda (the
  // super-admin edits it under Administration).
  if ((role?.seesAgenda ?? false) && role != Role.superAdmin)
    NavDest(
      '/protocol',
      AppIcons.calendarStar,
      AppIconsFill.calendarStar,
      l.protocolCalendar,
      group: NavGroup.resources,
    ),
  if ((role?.canReceiveVisitors ?? false) || role == Role.superAdmin)
    NavDest(
      '/wall',
      AppIcons.television,
      AppIconsFill.television,
      l.navWall,
      group: NavGroup.resources,
    ),
  if (role?.canManageVisitorCategories ?? false)
    NavDest(
      '/admin/visitor-categories',
      AppIcons.identificationBadge,
      AppIconsFill.identificationBadge,
      l.navVisitorCategories,
      group: NavGroup.admin,
    ),
  if (role == Role.superAdmin)
    NavDest(
      '/admin/accounts',
      AppIcons.shieldCheck,
      AppIconsFill.shieldCheck,
      l.navAccounts,
      group: NavGroup.admin,
      short: l.navAccountsShort,
    ),
  if (role == Role.superAdmin)
    NavDest(
      '/admin/devices',
      AppIcons.deviceTablet,
      AppIconsFill.deviceTablet,
      l.navDevices,
      group: NavGroup.admin,
    ),
  if (role == Role.superAdmin)
    NavDest(
      '/admin/audit',
      AppIcons.clockCounterClockwise,
      AppIconsFill.clockCounterClockwise,
      l.navAudit,
      group: NavGroup.admin,
    ),
  if (role == Role.superAdmin)
    NavDest(
      '/admin/protocol',
      AppIcons.calendarStar,
      AppIconsFill.calendarStar,
      l.protocolCalendar,
      group: NavGroup.admin,
    ),
  if (role == Role.superAdmin)
    NavDest(
      '/admin/settings',
      AppIcons.gearSix,
      AppIconsFill.gearSix,
      l.navSettings,
      group: NavGroup.admin,
    ),
];

/// The phone tab bar: the pages each role opens all day, the rest in
/// « Menu ». Pages the role cannot open are skipped.
const _phoneTabs = <Role, List<String>>{
  Role.minister: ['/', '/agenda', '/folders', '/audiences'],
  Role.secretariat: ['/', '/visitors', '/agenda', '/folders'],
  Role.secretaryGeneral: ['/', '/agenda', '/folders', '/audiences'],
  Role.sgSecretariat: ['/', '/visitors', '/agenda', '/folders'],
  Role.superAdmin: ['/', '/folders', '/directory', '/admin/accounts'],
};

List<NavDest> phoneTabsFor(
  List<NavDest> dests,
  Role? role, {
  bool simple = false,
}) {
  // Simple mode: Maintenant · À décider · Appeler, then the menu.
  if (simple && (role?.isPrincipal ?? false)) return dests.take(3).toList();
  final wanted = _phoneTabs[role];
  if (wanted == null) return dests.take(dests.length <= 4 ? 4 : 3).toList();
  return [for (final p in wanted) ...dests.where((d) => d.path == p)];
}

/// Frame of every signed-in screen: daylight background, navigation
/// (sidebar on wide screens, bottom bar on phones), and a page header with
/// title, live clock and date.
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.location,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showHeader = true,
    required this.child,
  });

  final String location;
  final String title;

  /// False when the page draws its own header (home banner).
  final bool showHeader;
  final String? subtitle;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider).value;
    final dests = navFor(
      l,
      user?.role,
      off: ref.watch(modulesOffProvider),
      simple: simpleNavOf(ref, user?.role),
      entrusted: ref.watch(entrustedPagesProvider),
    );
    final selected = dests
        .indexWhere((d) => d.path == location)
        .clamp(0, dests.length - 1);

    // Inside the persistent [NavFrame] on a wide window, the frame already
    // draws the background and the sidebar: the page is only its content,
    // so changing page never rebuilds or moves the sidebar.
    if (NavFrame.hostsSidebar(context)) {
      return BackButtonListener(
        onBackButtonPressed: () => _onBack(context),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            left: false,
            child: _Page(
              kicker: null,
              title: title,
              subtitle: subtitle,
              actions: actions,
              showHeader: showHeader,
              person: location == '/',
              // A landscape phone or a short window: the title folds away
              // on scroll so the content keeps the height.
              compact: MediaQuery.sizeOf(context).height < 520,
              child: child,
            ),
          ),
        ),
      );
    }

    return BackButtonListener(
      onBackButtonPressed: () => _onBack(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: DaylightBackground(
          clock: ref.watch(clockProvider),
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 1000;
              final group = dests
                  .where((d) => d.path == location)
                  .firstOrNull
                  ?.group;
              final page = _Page(
                kicker: group == null ? null : navGroupName(l, group),
                title: title,
                subtitle: subtitle,
                actions: actions,
                showHeader: showHeader,
                person: location == '/',
                compact: box.maxWidth < 700 || box.maxHeight < 520,
                child: child,
              );
              if (wide) {
                return Row(
                  children: [
                    _Sidebar(dests: dests, selected: selected),
                    Expanded(child: SafeArea(left: false, child: page)),
                  ],
                );
              }
              return Stack(
                children: [
                  Positioned.fill(
                    child: MediaQuery(
                      // Content scrolls under the floating bar.
                      data: MediaQuery.of(context).copyWith(
                        padding: MediaQuery.paddingOf(context).copyWith(
                          bottom:
                              MediaQuery.paddingOf(context).bottom +
                              (dests.length > 1
                                  ? _BottomNav.spaceOf(context) + 8
                                  : 0),
                        ),
                      ),
                      child: _BarInsetScope(
                        child: SafeArea(bottom: false, child: page),
                      ),
                    ),
                  ),
                  // One page needs no bar: the way out is in its header.
                  if (dests.length > 1)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _BottomNav(dests: dests, here: location),
                    ),
                  if (dests.length > 1 && ref.watch(spokenButtonProvider))
                    const Positioned.fill(child: SpokenButton()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Folded sidebar (icons only) on wide windows, kept on the device.
abstract final class SidebarPref {
  static const _key = 'sidebar_collapsed';
  static bool collapsed = false;

  static Future<void> load() async {
    try {
      collapsed =
          (await SharedPreferences.getInstance()).getBool(_key) ?? false;
    } on Object {
      collapsed = false; // No storage (tests).
    }
  }
}

final sidebarCollapsedProvider = NotifierProvider<SidebarCollapsed, bool>(
  SidebarCollapsed.new,
);

class SidebarCollapsed extends Notifier<bool> {
  @override
  bool build() => SidebarPref.collapsed;

  void toggle() {
    state = !state;
    SidebarPref.collapsed = state;
    SharedPreferences.getInstance()
        .then((p) => p.setBool(SidebarPref._key, state))
        .catchError((_) => true);
  }
}

/// Minister / SG: « Tout afficher » (every page) instead of the simple
/// mode, kept on the device. Off by default.
abstract final class PrincipalNavPref {
  static const _key = 'principal_full_nav';
  static bool full = false;

  static Future<void> load() async {
    try {
      full = (await SharedPreferences.getInstance()).getBool(_key) ?? false;
    } on Object {
      full = false; // No storage (tests).
    }
  }
}

final principalFullNavProvider = NotifierProvider<PrincipalFullNav, bool>(
  PrincipalFullNav.new,
);

class PrincipalFullNav extends Notifier<bool> {
  @override
  bool build() => PrincipalNavPref.full;

  void toggle() {
    state = !state;
    PrincipalNavPref.full = state;
    SharedPreferences.getInstance()
        .then((p) => p.setBool(PrincipalNavPref._key, state))
        .catchError((_) => true);
  }
}

/// « Tout afficher » / « Mode simple » for the minister and SG: one quiet
/// row under the navigation.
class ModeSwitchLink extends ConsumerWidget {
  const ModeSwitchLink({super.key, this.compact = false});

  /// Icon only (folded sidebar).
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentUserProvider).value?.role;
    if (!(role?.isPrincipal ?? false)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final full = ref.watch(principalFullNavProvider);
    final label = full ? l.navSimpleMode : l.navShowAll;
    final hint = full ? l.navSimpleHint : l.navShowAllHint;
    final icon = full ? AppIcons.squaresFour : AppIcons.dotsNine;
    final text = Theme.of(context).textTheme;
    void go() {
      HapticFeedback.selectionClick();
      ref.read(principalFullNavProvider.notifier).toggle();
    }

    if (compact) {
      return Tooltip(
        message: label,
        child: IconButton(
          onPressed: go,
          icon: Icon(icon, size: 20, color: Palette.muted),
        ),
      );
    }
    return Pressable(
      onTap: go,
      radius: 14,
      semanticLabel: label,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.s,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Palette.muted),
            const Padding(padding: EdgeInsetsDirectional.only(end: 14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Seat(
                    big: isArabic(context) ? -1.8 : -3.8,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelLarge?.copyWith(
                        fontSize: 14,
                        height: 1.35,
                        color: Palette.text,
                      ),
                    ),
                  ),
                  Text(
                    hint,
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
    );
  }
}

/// Phone menu, Minister and SG: simple mode or every page, side by side,
/// so the one in use shows at a glance.
class _ModeSegments extends ConsumerWidget {
  const _ModeSegments();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentUserProvider).value?.role;
    if (!(role?.isPrincipal ?? false)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: Segmented<bool>(
        value: ref.watch(principalFullNavProvider),
        segments: [
          Segment(false, l.navSimpleMode),
          Segment(true, l.navShowAll),
        ],
        onChanged: (full) {
          if (full != ref.read(principalFullNavProvider)) {
            ref.read(principalFullNavProvider.notifier).toggle();
          }
        },
      ),
    );
  }
}

/// The frame that stays put while signed-in pages change (a [ShellRoute]
/// builder). On wide windows it owns the background and the sidebar, so the
/// sidebar keeps its scroll and never fades with the page; on narrower ones
/// each [AppShell] draws its own navigation as before.
class NavFrame extends ConsumerWidget {
  const NavFrame({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const wideWidth = 1000.0;

  /// True when an enclosing [NavFrame] already shows the sidebar.
  static bool hostsSidebar(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FrameScope>()?.wide ?? false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = MediaQuery.sizeOf(context).width >= wideWidth;
    if (!wide) return _FrameScope(wide: false, child: child);
    final board = location == '/' && ref.watch(officeBoardOnProvider);
    final spoken = !board && ref.watch(spokenButtonProvider);
    final l = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider).value;
    final dests = navFor(
      l,
      user?.role,
      off: ref.watch(modulesOffProvider),
      simple: simpleNavOf(ref, user?.role),
      entrusted: ref.watch(entrustedPagesProvider),
    );
    final selected = dests
        .indexWhere((d) => d.path == location)
        .clamp(0, dests.length - 1);
    final page = Scaffold(
      backgroundColor: Colors.transparent,
      body: DaylightBackground(
        clock: ref.watch(clockProvider),
        child: Row(
          children: [
            // The big screen of the office is all boxes.
            if (board)
              const SizedBox.shrink()
            else
              _Sidebar(dests: dests, selected: selected),
            Expanded(
              child: _FrameScope(wide: true, spoken: spoken, child: child),
            ),
          ],
        ),
      ),
    );
    return spoken
        ? Stack(
            children: [
              Positioned.fill(child: page),
              const Positioned.fill(child: SpokenButton()),
            ],
          )
        : page;
  }
}

/// Space to leave under the last item of a page's scroll view: the
/// device's own inset, the phone tab bar when there is one, and a breath.
/// Works from the screen's own context (above [AppShell], where the tab
/// bar is not yet in the padding) and from inside it.
double pageEndPadding(BuildContext context) {
  final inside =
      context.dependOnInheritedWidgetOfExactType<_BarInsetScope>() != null;
  final spoken =
      context.dependOnInheritedWidgetOfExactType<_FrameScope>()?.spoken ??
      false;
  final phoneBar =
      !inside && MediaQuery.sizeOf(context).width < NavFrame.wideWidth;
  return MediaQuery.paddingOf(context).bottom +
      (phoneBar ? _BottomNav.spaceOf(context) + 8 : 0) +
      (spoken ? 70 : 0) +
      Space.xl;
}

/// Marks the part of a phone page whose padding already holds the tab bar.
class _BarInsetScope extends InheritedWidget {
  const _BarInsetScope({required super.child});

  @override
  bool updateShouldNotify(_BarInsetScope old) => false;
}

class _FrameScope extends InheritedWidget {
  const _FrameScope({
    required this.wide,
    this.spoken = false,
    required super.child,
  });
  final bool wide;

  /// The round « Parler » floats over the foot of the page.
  final bool spoken;

  @override
  bool updateShouldNotify(_FrameScope old) =>
      old.wide != wide || old.spoken != spoken;
}

/// What the page is painted on (a shade deeper on phones).
Color _pageColor(BuildContext context) =>
    tonedTitles(context) ? Palette.pageDeep : Palette.page;

/// Phones: back, tools and the page's main action on one line; under it the
/// bold title, which has the whole width and so never
/// breaks inside a word. On scroll all of it folds into the first line.
class _PhoneHeader extends StatelessWidget {
  const _PhoneHeader({
    required this.title,
    required this.folded,
    required this.action,
    this.low = false,
    this.person = false,
  });

  /// The page is the whole app of the person: their initials close the line.
  final bool person;

  /// A phone on its side: the title shares the line of the tools.
  final bool low;
  final String title;
  final bool folded;
  final PillButton? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const motion = Duration(milliseconds: 220);
    Widget heading(double size, {int lines = 1}) => Text(
      title,
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: text.displaySmall?.copyWith(
        fontSize: size,
        height: rtl ? 1.45 : 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: rtl ? null : -.21,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const _BackArrow(),
            if (low)
              Expanded(child: Semantics(header: true, child: heading(28)))
            else
              Expanded(
                child: AnimatedOpacity(
                  duration: motion,
                  opacity: folded ? 1 : 0,
                  child: ExcludeSemantics(
                    child: folded ? heading(16) : const SizedBox(height: 24),
                  ),
                ),
              ),
            if (low) const SizedBox(width: Space.s),
            const HeaderTools(),
            if (person) ...[const SizedBox(width: Space.s), const UserDot()],
            if (action != null) ...[
              const SizedBox(width: Space.s),
              Bleed(
                end: 2,
                child: Semantics(
                  button: true,
                  enabled: action!.onPressed != null,
                  label: action!.label,
                  excludeSemantics: true,
                  onTap: action!.onPressed,
                  child: Tooltip(
                    message: action!.label,
                    child: Container(
                      width: 48,
                      height: 48,
                      padding: const EdgeInsets.all(2),
                      child: Material(
                        color: Palette.ink,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: action!.onPressed,
                          child: IconTheme(
                            data: IconThemeData(color: Palette.onInk, size: 20),
                            child: Center(child: action!.icon),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        AnimatedSize(
          duration: motion,
          curve: Motion.out,
          alignment: Alignment.topCenter,
          child: folded
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(Space.xs, 10, Space.xs, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(header: true, child: heading(26, lines: 2)),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _Page extends StatefulWidget {
  const _Page({
    required this.kicker,
    required this.title,
    required this.subtitle,
    required this.actions,
    required this.showHeader,
    required this.compact,
    required this.child,
    this.person = false,
  });

  /// See [_PhoneHeader.person].
  final bool person;

  /// Phones: the small line above the title (« SUIVI »).
  final String? kicker;
  final bool showHeader;
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool compact;
  final Widget child;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  /// Phones: once the list scrolls, the large title folds into a slim
  /// bar (as in native apps) and gives its height back to the content.
  bool _collapsed = false;

  bool _onScroll(ScrollNotification n) {
    if (!widget.compact || !widget.showHeader) return false;
    if (n.metrics.axis != Axis.vertical) return false;
    final y = n.metrics.pixels;
    // On its side the whole header leaves with the page, as long as the page
    // stays longer than the room it gains.
    if (!_collapsed &&
        isLowScreen(context) &&
        n.metrics.maxScrollExtent < 180) {
      return false;
    }
    // Hysteresis: fold past 32 px, unfold back near the top, so the
    // header never flickers while the list moves.
    if (!_collapsed && y > 32) {
      setState(() => _collapsed = true);
    } else if (_collapsed && y < 4) {
      setState(() => _collapsed = false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final compact = widget.compact;
    final folded = compact && _collapsed;
    // A phone on its side: title, action and tools share one line.
    final low = compact && tonedTitles(context) && isLowScreen(context);
    final phone = compact && tonedTitles(context) && isPhoneWidth(context);
    // An upright tablet has no sidebar: its page is drawn a size down.
    final upright = MediaQuery.sizeOf(context).width < NavFrame.wideWidth;
    final pad = phone
        ? Space.m
        : low
        ? Space.l
        : compact
        ? 20.0
        : upright
        ? Space.xl2
        : MediaQuery.sizeOf(context).width < 1280
        ? 28.0
        : Space.xl;
    // Phones: a page's single main action is a round button on the top
    // line; several stay a row of buttons under the title.
    final pills = widget.actions.whereType<PillButton>().toList();
    final sole = pills.length == 1 ? pills.first : null;
    final round = (phone || low) && sole != null && sole.icon is Icon
        ? sole
        : null;
    final actions = [
      for (final a in widget.actions)
        if (a != round) a,
    ];
    const motion = Duration(milliseconds: 220);
    // Long phone titles step down a size so they hold on one line.
    final long = widget.title.characters.length > 16;
    final big = compact
        ? text.displaySmall?.copyWith(
            fontSize: long ? 24 : 30,
            height: headLine(context, 1.15),
          )
        : upright
        ? pageTitle(
            context,
            text.displaySmall?.copyWith(
              fontSize: 28,
              height: headLine(context, 1.2),
            ),
          )
        : pageTitle(context, text.displaySmall);
    final small = text.displaySmall?.copyWith(
      fontSize: 21,
      height: headLine(context, 1.2),
    );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        pad,
        low
            ? 14
            : phone
            ? 17
            : compact
            ? Space.m
            : Space.l,
        // The page's own margin, and the window's.
        phone || low || compact || upright ? pad : Space.xl,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showHeader && phone)
            _PhoneHeader(
              title: widget.title,
              folded: folded,
              action: round,
              person: widget.person,
            )
          else if (widget.showHeader && low)
            AnimatedSize(
              duration: motion,
              curve: Motion.out,
              alignment: Alignment.bottomCenter,
              child: folded
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PhoneHeader(
                          title: widget.title,
                          folded: true,
                          low: true,
                          person: widget.person,
                          action: round,
                        ),
                        if (actions.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Wrap(
                              spacing: Space.s,
                              runSpacing: Space.s,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: actions,
                            ),
                          ),
                      ],
                    ),
            )
          else if (widget.showHeader) ...[
            Row(
              crossAxisAlignment: folded
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: folded || compact ? 0 : 11),
                  child: const _BackArrow(),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!compact && !upright && isRoomyScreen(context))
                        Padding(
                          padding: EdgeInsets.only(
                            top: isArabic(context) ? 4.2 : 1.5,
                          ),
                        ),
                      AnimatedDefaultTextStyle(
                        duration: motion,
                        curve: Motion.out,
                        style: (folded ? small : big) ?? const TextStyle(),
                        child: Text(
                          widget.title,
                          // Phones: two lines rather than a cut title,
                          // one once folded.
                          maxLines: compact && !folded ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (widget.subtitle != null && !compact) ...[
                        Padding(
                          // Arabic titles stand on a taller line.
                          padding: EdgeInsets.only(
                            top: upright
                                ? 5.5
                                : isArabic(context) && isRoomyScreen(context)
                                ? 13.5
                                : 6,
                          ),
                        ),
                        Text(
                          widget.subtitle!,
                          style: text.bodyMedium?.copyWith(
                            color: Palette.muted,
                            fontSize: 15,
                            height: 1.3,
                            letterSpacing: isArabic(context)
                                ? 0
                                : isRoomyScreen(context)
                                ? -.35
                                : -.275,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Title, day/night and bell only, as in Apple's apps: the
                // clock lives on the home page.
                // In the middle of the title and its line of help.
                Padding(
                  padding: EdgeInsets.only(
                    top: folded || compact
                        ? 0
                        : upright
                        ? 10
                        : 8,
                  ),
                  child: Row(
                    children: [
                      const HeaderTools(),
                      if (widget.person && upright) ...[
                        const SizedBox(width: Space.s),
                        const UserDot(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
          if (actions.isNotEmpty && !(low && widget.showHeader)) ...[
            AnimatedContainer(
              duration: motion,
              height: folded
                  ? Space.s
                  : phone
                  ? 18
                  : upright
                  ? arabicWide(context, 2.4, 2.6) + 24.5
                  : isRoomyScreen(context)
                  ? arabicWide(context, 2.4) + 26.5
                  : 28,
            ),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
          AnimatedContainer(
            duration: motion,
            // Pages that draw their own top (the home) start as high as
            // the others.
            height: compact && !widget.showHeader
                ? 0
                : low
                ? (folded ? 0 : 14)
                : compact
                ? (folded
                      ? Space.s
                      : !phone
                      ? Space.m
                      : actions.isEmpty
                      ? 18
                      : 14)
                : !widget.showHeader
                ? 0
                : actions.isEmpty
                ? (upright
                      ? arabicWide(context, 2.4, 2.6) + 24.5
                      : isRoomyScreen(context)
                      ? arabicWide(context, 2.4) + 26.5
                      : 28)
                : 20,
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: compact
                  ? Stack(
                      children: [
                        _PullToRefresh(child: widget.child),
                        // Folded: the list melts under the bar instead of
                        // being cut by a hard edge. A painted veil, not a
                        // mask: a mask renders the whole page offscreen on
                        // every scroll frame.
                        PositionedDirectional(
                          top: 0,
                          start: 0,
                          end: 0,
                          height: Space.l,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              duration: motion,
                              opacity: folded ? 1 : 0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      _pageColor(context),
                                      _pageColor(context).withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : widget.child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Phones: pull down to reconnect the live lists (after a network
/// change, for instance). Data is live anyway; this is the reassurance.
class _PullToRefresh extends ConsumerWidget {
  const _PullToRefresh({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RefreshIndicator(
    color: Palette.gold,
    backgroundColor: Palette.surfaceHigh,
    onRefresh: () async {
      HapticFeedback.lightImpact();
      ref
        ..invalidate(foldersProvider)
        ..invalidate(myFoldersProvider)
        ..invalidate(audiencesProvider)
        ..invalidate(myAudiencesProvider)
        ..invalidate(instructionsProvider)
        ..invalidate(myInstructionsProvider)
        ..invalidate(meetingsProvider)
        ..invalidate(myMeetingsProvider)
        ..invalidate(todayVisitsProvider)
        ..invalidate(todayAgendaProvider)
        ..invalidate(todaySummonsProvider)
        ..invalidate(staffPeopleProvider);
      await Future<void>.delayed(const Duration(milliseconds: 700));
    },
    child: child,
  );
}

/// Live time (updates every second), and full date.
class HeaderClock extends ConsumerWidget {
  const HeaderClock({super.key, this.showDate = true});

  /// False where the page already shows the date (principal home).
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    final now = ref.watch(minuteProvider);
    final hhmm = latinDigits(DateFormat.Hm(locale).format(now));
    final date = latinDigits(DateFormat.yMMMMEEEEd(locale).format(now));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              hhmm,
              style: TextStyle(
                fontFamily: Fonts.title,
                fontSize: showDate ? 30 : 48,
                letterSpacing: showDate ? -.6 : -3.9,
                fontWeight: FontWeight.w300,
                height: 1,
                color: Palette.text,
                fontFeatures: [
                  FontFeature.liningFigures(),
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
            if (showDate) ...[
              const SizedBox(height: 8),
              Text(
                date[0].toUpperCase() + date.substring(1),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({required this.dests, required this.selected});

  final List<NavDest> dests;
  final int selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final bar = AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Motion.out,
      // Boxed: the margin comes out of the same 280 px, so pages keep
      // their width.
      width: collapsed ? _Rail.width : _wide(context),
      clipBehavior: Clip.antiAlias,
      // Boxed look: the sidebar floats as a box of its own, like the
      // sidebars of Apple's apps.
      decoration: lookBoxed
          ? cardDecoration(context)
          : BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              border: BorderDirectional(end: BorderSide(color: Palette.stroke)),
            ),
      child: Stack(
        children: [
          Positioned.fill(
            child: StarLattice(
              cell: 44,
              color: Palette.accent.withValues(alpha: 0.04),
            ),
          ),
          SafeArea(
            right: false,
            // While the width moves, the rail shows until the full
            // layout has room: nothing squeezes or overflows.
            child: LayoutBuilder(
              builder: (context, box) => box.maxWidth < 260
                  ? _Rail(dests: dests, selected: selected)
                  : _full(context, ref, l, text, ar),
            ),
          ),
        ],
      ),
    );
    if (!lookBoxed) return bar;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(Space.sm, Space.sm, 0, Space.sm),
      child: bar,
    );
  }

  /// Big tablets, where the text is a size up, give the sidebar more room.
  static double _wide(BuildContext context) =>
      isRoomyScreen(context) ? 300 : 268;

  Widget _full(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    TextTheme text,
    bool ar,
  ) {
    // The card's own width (boxed: the margin comes out of 280 px), so the
    // rows keep the same inset on both sides.
    final w = _wide(context);
    return OverflowBox(
      alignment: AlignmentDirectional.topStart,
      minWidth: w,
      maxWidth: w,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 22, 13, 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Space.s),
              child: Row(
                children: [
                  const AppMonogram(size: 38),
                  const Padding(padding: EdgeInsetsDirectional.only(end: 10)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            'Smart Secretariat',
                            style: text.titleLarge?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.25,
                            ),
                            maxLines: 1,
                          ),
                        ),
                        Text(
                          ref
                              .watch(settingsProvider)
                              .ministry(
                                Localizations.localeOf(context).languageCode ==
                                    'ar',
                              ),
                          style: text.bodySmall?.copyWith(fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Its thumb room runs over the row's own margin.
                  Transform.translate(
                    offset: Offset(ar ? -Space.s : Space.s, 0),
                    child: _FoldButton(),
                  ),
                ],
              ),
            ),
            if (lookOrnaments) ...[
              SizedBox(height: Space.l),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: Space.s),
                child: Frieze(height: 10, opacity: .35),
              ),
              SizedBox(height: Space.m),
            ] else
              const Padding(padding: EdgeInsets.only(top: 14.4)),
            // One page only: nothing to look for.
            if (dests.length > 1) ...[
              const Bleed(vertical: 2, child: SearchLauncher()),
              const Padding(padding: EdgeInsets.only(top: 14)),
            ],
            const OfficeSwitch(height: 50),
            // More air under the switch, where there is one.
            SizedBox(height: OfficeSwitch.shows(ref) ? Space.card : Space.m),
            Expanded(
              child: _NavList(dests: dests, selected: selected),
            ),
            ModeSwitchLink(),
            const SizedBox(height: Space.s),
            Container(height: 1, color: Palette.border),
            const SizedBox(height: Space.sm),
            // The look moved to the page header, beside the bell (Amar,
            // 21 Dec): the language gets the whole row and its full names.
            const _LanguageToggle(height: 50),
            const Padding(padding: EdgeInsets.only(top: 10)),
            _UserCard(),
          ],
        ),
      ),
    );
  }
}

/// Folds or unfolds the sidebar.
class _FoldButton extends ConsumerWidget {
  const _FoldButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Points the way the sidebar will move.
    final towardsStart = !collapsed;
    // The bare sidebar glyph, as in Apple's apps: quiet beside the brand,
    // still a full thumb to tap.
    return Tooltip(
      message: collapsed ? l.sidebarExpand : l.sidebarCollapse,
      child: Semantics(
        button: true,
        label: collapsed ? l.sidebarExpand : l.sidebarCollapse,
        child: InkWell(
          onTap: () => ref.read(sidebarCollapsedProvider.notifier).toggle(),
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.button),
          ),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Transform.flip(
                // The panel side of the glyph sits on the sidebar's side.
                flipX: (towardsStart == rtl),
                child: Icon(
                  AppIcons.sidebarSimple,
                  size: 20,
                  color: Palette.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The folded sidebar: brand, unfold, search, icons with tooltips and
/// counters, and the signed-in person.
class _Rail extends ConsumerWidget {
  const _Rail({required this.dests, required this.selected});
  static const width = 88.0;

  final List<NavDest> dests;
  final int selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider).value;
    return OverflowBox(
      alignment: AlignmentDirectional.topStart,
      minWidth: width,
      maxWidth: width,
      child: Padding(
        padding: EdgeInsets.fromLTRB(Space.sm, Space.l, Space.sm, Space.m),
        child: Column(
          children: [
            AppMonogram(size: 40),
            SizedBox(height: Space.s),
            _FoldButton(),
            const SizedBox(height: Space.xs),
            Tooltip(
              message: '${l.searchButton} · Ctrl K',
              child: _RailButton(
                label: l.searchButton,
                icon: AppIcons.magnifyingGlass,
                onTap: () => showCommandPalette(context),
              ),
            ),
            const SizedBox(height: Space.s),
            Expanded(
              child: _NavList(dests: dests, selected: selected, rail: true),
            ),
            const ModeSwitchLink(compact: true),
            const SizedBox(height: Space.s),
            if (user != null) ...[
              Tooltip(
                message: '${user.displayName} · ${roleName(l, user.role)}',
                child: GoldAvatar(
                  initials: user.initials,
                  size: 34,
                  letters: 12,
                ),
              ),
              const SizedBox(height: Space.xs),
              _RailButton(
                label: l.signOut,
                icon: AppIcons.signOut,
                onTap: () => ref.read(authRepositoryProvider).signOut(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 56,
          height: 48,
          child: Icon(icon, size: 22, color: Palette.muted),
        ),
      ),
    ),
  );
}

class _NavItem extends ConsumerWidget {
  const _NavItem({
    super.key,
    required this.dest,
    required this.selected,
    this.tall = false,
  });

  /// A short menu without group names: a little larger.
  final bool tall;

  final NavDest dest;
  final bool selected;

  /// Closes the account sheet before navigating.

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(navCountsProvider.select((m) => m[dest.path]));
    return Padding(
      // Desktop sidebar rows, mouse-sized like Apple Mail's: the whole
      // list fits a 900 px screen.
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          hoverColor: Palette.text.withValues(alpha: .04),
          onTap: () {
            final router = GoRouter.of(context);
            router.go(dest.path);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            // Mouse rows on the web dashboard; thumb rows on tablets.
            height: ref.watch(surfaceProvider) == Surface.device
                ? 48
                : tall
                ? 42
                : 40,
            padding: const EdgeInsetsDirectional.only(start: 10, end: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              // Mockup sidebar: the page you're on sits in a soft grey pill.
              color: selected ? Palette.inner : null,
            ),
            child: Row(
              children: [
                // Its page's colour, as in Apple's Settings sidebar.
                ToneIcon(dest.selectedIcon, toneOfPage(dest.path), size: 26),
                const Padding(padding: EdgeInsetsDirectional.only(end: 11)),
                // Always one line: a long label shrinks a little rather
                // than wrap ("Catégories de visiteurs").
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      dest.label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: tall ? 15 : 14,
                        fontWeight: FontWeight.w400,
                        color: Palette.text,
                      ),
                    ),
                  ),
                ),
                if (count != null && count.count > 0) ...[
                  NavBadge(count: count),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Signed-in person with the sign-out button (sidebar and account sheet).
class _UserCard extends ConsumerWidget {
  const _UserCard({this.menu = false});

  /// In the phone menu it has the room of a row; in the side bar it is slim.
  final bool menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider).value;
    if (user == null) return const SizedBox.shrink();
    return Container(
      padding: menu
          ? const EdgeInsetsDirectional.fromSTEB(16, 9, 6, 9)
          : const EdgeInsetsDirectional.fromSTEB(Space.s, Space.s, 0, Space.s),
      // The side menu is a box already.
      decoration: !menu
          ? null
          : boxed(
              context,
              BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Palette.stroke),
                gradient: Elevation.fill,
                boxShadow: Elevation.card,
              ),
            ),
      child: Row(
        children: [
          GoldAvatar(
            initials: user.initials,
            size: menu ? 38 : 34,
            letters: menu ? 13 : 12,
          ),
          Padding(padding: EdgeInsetsDirectional.only(end: menu ? 11 : 8)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // One line each: long words shrink a little rather than
                // break or get cut ("Super-administrateur").
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    user.displayName.replaceAll('-', '\u2011'),
                    style: text.titleMedium?.copyWith(
                      fontSize: 13,
                      letterSpacing: -.3,
                    ),
                    maxLines: 1,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    // Its name says the role already.
                    user.role == Role.superAdmin && (user.email ?? '') != ''
                        ? user.email!
                        : roleName(l, user.role).replaceAll('-', '\u2011'),
                    style: text.bodySmall?.copyWith(
                      fontSize: 12,
                      color: Palette.muted,
                    ),
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
          Bleed(
            end: menu ? 0 : 7,
            child: IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: l.signOut,
              icon: Transform.flip(
                flipX: Directionality.of(context) == TextDirection.rtl,
                child: Icon(AppIcons.signOut, size: 20, color: Palette.text),
              ),
              onPressed: () {
                Navigator.of(context).maybePop();
                ref.read(authRepositoryProvider).signOut();
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Phone and tablet navigation. The last item opens the account sheet:
/// person, sign-out, language, and the pages that do not fit the bar.
class _BottomNav extends ConsumerWidget {
  const _BottomNav({required this.dests, required this.here});

  final List<NavDest> dests;

  /// The page shown; one that is in no menu (« À décider ») lights « Menu ».
  final String here;

  /// Apple's floating tab bar: a capsule with air on every side.
  static const _barHeight = 62.0;

  /// On its side the phone gets a slim bar, icon and name on one line.
  static const _lowHeight = 50.0;

  /// The bar and the air under it.
  static double spaceOf(BuildContext context) =>
      isLowScreen(context) ? _lowHeight + Space.s : _barHeight + Space.sm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final low = isLowScreen(context);
    // « Parler » stands beside the bar until it is moved elsewhere.
    final speaks =
        ref.watch(spokenButtonProvider) &&
        ref.watch(spokenSpotProvider) == null;
    final user = ref.watch(currentUserProvider).value;
    final shown = phoneTabsFor(
      dests,
      user?.role,
      simple: simpleNavOf(ref, user?.role),
    );
    final overflowSelected = !shown.any((d) => d.path == here);
    final counts = ref.watch(navCountsProvider);
    final shownPaths = {for (final d in shown) d.path};
    // The menu shows a dot when something waits behind one of its pages.
    final menuWaits = counts.entries.any(
      (e) =>
          !shownPaths.contains(e.key) &&
          e.value.count > 0 &&
          dests.any((d) => d.path == e.key),
    );

    // Apple's tab: icon over label, both blue on the chosen one, over the
    // grey capsule that glides from tab to tab.
    final at = shown.indexWhere((d) => d.path == here);
    final chosen = at < 0 ? shown.length : at;
    Widget item({
      required IconData icon,
      required IconData selectedIcon,
      Widget? leading,
      required String label,
      required bool on,
      required VoidCallback onTap,
      NavCount? count,
      bool dot = false,
    }) => Expanded(
      child: Semantics(
        button: true,
        selected: on,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox.expand(
            child: Flex(
              direction: low ? Axis.horizontal : Axis.vertical,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // The active tab: filled icon and name in blue, on grey.
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    leading ??
                        Icon(
                          on ? selectedIcon : icon,
                          size: low ? 20 : 24,
                          color: on ? Palette.gold : Palette.text,
                        ),
                    if (count != null && count.count > 0)
                      PositionedDirectional(
                        top: -7,
                        end: -11,
                        child: NavBadge(count: count, compact: true),
                      )
                    else if (dot)
                      const PositionedDirectional(
                        top: -2,
                        end: -4,
                        child: _Dot(),
                      ),
                  ],
                ),
                // Room for the counter between the icon and the name.
                low
                    ? SizedBox(
                        width: count != null && count.count > 0
                            ? Space.m
                            : Space.s,
                      )
                    : const Padding(padding: EdgeInsets.only(top: 7)),
                Flexible(
                  child: ExcludeSemantics(
                    // Large text: a name a little smaller, never cut.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: low ? 13 : 11,
                          letterSpacing: low ? -.13 : -.11,
                          fontWeight: FontWeight.w600,
                          color: on ? Palette.gold : Palette.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Solid, not frosted: a blur under the bar re-filters the page on every
    // scroll frame, and at 90 % opacity it barely showed anyway.
    Widget placed(BoxDecoration look, [Widget? child]) => SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, box) {
          final across = box.maxWidth;
          return Align(
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 560),
              height: low ? _lowHeight : _barHeight,
              margin: EdgeInsetsDirectional.fromSTEB(
                speaks ? SpokenPlace.home(context, across).dx : Space.m,
                low ? Space.s : Space.sm,
                speaks ? SpokenPlace.besideBar(context, across) : Space.m,
                low ? Space.s : Space.sm,
              ),
              padding: const EdgeInsets.all(3),
              decoration: look,
              child: child,
            ),
          );
        },
      ),
    );
    return RepaintBoundary(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The shadow lies under the page's veil, as on the web: it only
          // shows softly above the bar.
          Positioned.fill(
            child: placed(
              BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.chip),
                boxShadow: Elevation.bar,
              ),
              const SizedBox.expand(),
            ),
          ),
          // The page melts away under the bar instead of showing through.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: (low ? 74 : 96) + MediaQuery.paddingOf(context).bottom,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, .78],
                    colors: [
                      _pageColor(context).withValues(alpha: 0),
                      _pageColor(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
          placed(
            floatDecoration(shadow: const []),
            Stack(
              children: [
                AnimatedAlign(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 380),
                  curve: Motion.glide,
                  alignment: AlignmentDirectional(
                    shown.isEmpty ? 0 : chosen * 2 / shown.length - 1,
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: 1 / (shown.length + 1),
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Palette.innerHigh,
                        borderRadius: BorderRadius.circular(Radii.chip),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < shown.length; i++)
                      item(
                        icon: shown[i].icon,
                        selectedIcon: shown[i].selectedIcon,
                        label: shown[i].short ?? shown[i].label,
                        on: shown[i].path == here,
                        count: counts[shown[i].path],
                        onTap: () => context.go(shown[i].path),
                      ),
                    item(
                      icon: AppIcons.list,
                      selectedIcon: AppIcons.list,
                      label: l.menu,
                      on: overflowSelected,
                      dot: menuWaits,
                      onTap: () => _openAccountSheet(context, shownPaths, here),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openAccountSheet(
    BuildContext context,
    Set<String> shownPaths,
    String here,
  ) => showAppDialog<void>(
    context: context,
    // Built from the live language and role, so switching the language in
    // the sheet relabels its links at once.
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final role = ref.watch(currentUserProvider).value?.role;
        final simple = simpleNavOf(ref, role);
        final all = navFor(
          AppLocalizations.of(context),
          role,
          off: ref.watch(modulesOffProvider),
          simple: simple,
          entrusted: ref.watch(entrustedPagesProvider),
        );
        // The tabs follow the mode too: recompute them here so the menu
        // stays right right after « Tout afficher ».
        final tabs = {
          for (final d in phoneTabsFor(all, role, simple: simple)) d.path,
        };
        final overflow = all.where((d) => !tabs.contains(d.path)).toList();
        final groups = [
          for (final g in NavGroup.values)
            if (overflow.any((d) => d.group == g)) g,
        ];
        void close() => Navigator.of(context).pop();
        return SheetFrame(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Always in view, however far the list is scrolled.
              MeterTap(
                child: SheetHeader(
                  title: AppLocalizations.of(context).menu,
                  onClose: close,
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(Space.m, 2, Space.m, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _UserCard(menu: true),
                      // Simple / full mode first: no scrolling to find it. The
                      // menu stays open and its pages change in place.
                      if (role != Role.wallScreen) ...[
                        const SizedBox(height: Space.sm),
                        const SearchLauncher(menu: true),
                      ],
                      if (OfficeSwitch.shows(ref)) ...[
                        const SizedBox(height: Space.sm),
                        const OfficeSwitch(),
                      ],
                      const _ModeSegments(),
                      // Each group of pages under its title; one group
                      // alone needs none.
                      if (overflow.isNotEmpty) ...[
                        for (final g in groups) ...[
                          if (groups.length > 1)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                16,
                                // The search field has room of its own.
                                g == groups.first &&
                                        !OfficeSwitch.shows(ref) &&
                                        !(role?.isPrincipal ?? false)
                                    ? 16
                                    : 18,
                                16,
                                9.5,
                              ),
                              child: GroupTitle(
                                navGroupName(AppLocalizations.of(context), g),
                              ),
                            )
                          else
                            const SizedBox(height: Space.m),
                          _menuGrid([
                            for (final d in overflow)
                              if (d.group == g) d,
                          ], here),
                        ],
                      ],
                      const Padding(padding: EdgeInsets.only(top: 13)),
                      const _LookToggle(),
                      const Padding(padding: EdgeInsets.only(top: 13)),
                      const _LanguageToggle(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Android back: closes what is open above the page first (a dialog or
/// sheet on the root navigator, then a card sheet on the page's own
/// navigator), and only then returns to the previous screen. Uses
/// maybePop so a form that guards unsaved input can still refuse.
Future<bool> _onBack(BuildContext context) async {
  final root = Navigator.of(context, rootNavigator: true);
  if (root.canPop()) {
    await root.maybePop();
    return true;
  }
  final local = Navigator.maybeOf(context);
  if (local != null && local != root && local.canPop()) {
    await local.maybePop();
    return true;
  }
  return navHistory.back();
}

/// Segmented control of Ivoire & encre: a soft inner track, the chosen
/// segment lifted as a small white box (Apple's segmented control).
class _LanguageToggle extends ConsumerWidget {
  const _LanguageToggle({this.height});
  final double? height;

  static const compact = false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Segmented<String>(
      height: height,
      value: ref.watch(localeProvider).languageCode,
      onChanged: (code) => ref.read(localeProvider.notifier).set(Locale(code)),
      segments: [
        Segment(
          'fr',
          l.languageFrench,
          fontFamily: Fonts.sans,
          short: compact ? 'FR' : null,
        ),
        Segment(
          'ar',
          l.languageArabic,
          fontFamily: Fonts.arabic,
          short: compact ? 'عربي' : null,
        ),
      ],
    );
  }
}

/// The bell and, beside it, the look button (Amar, 21 Dec 2026).
class HeaderTools extends ConsumerWidget {
  const HeaderTools({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bell = NoticeBell.shows(context, ref);
    // One capsule for both, as Apple groups the buttons of a bar: 42 from
    // one icon to the next, while each keeps 48 for the finger.
    return SizedBox(
      width: bell ? 92 : 48,
      height: 48,
      child: Stack(
        children: [
          Positioned.fill(
            top: 2,
            bottom: 2,
            child: DecoratedBox(decoration: floatDecoration()),
          ),
          PositionedDirectional(
            start: bell ? 1 : 0,
            child: const LookButton(bare: true),
          ),
          if (bell)
            const PositionedDirectional(
              start: 43,
              child: NoticeBell(bare: true),
            ),
        ],
      ),
    );
  }
}

/// Who is signed in, as initials at the end of the first line; a tap offers
/// the way out.
class UserDot extends ConsumerWidget {
  const UserDot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider).value;
    if (user == null) return const SizedBox.shrink();
    return Bleed(
      end: 2,
      child: AppMenu(
        items: [
          AppMenuItem(
            label: l.signOut,
            icon: AppIcons.signOut,
            onTap: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
        builder: (context, toggle) => Pressable(
          radius: 999,
          semanticLabel: user.displayName,
          onTap: toggle,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: GoldAvatar(initials: user.initials, size: 44),
          ),
        ),
      ),
    );
  }
}

/// Round header button showing the current look (sun, moon, half or
/// device). A tap opens a small menu of the four choices.
class LookButton extends ConsumerWidget {
  const LookButton({super.key, this.bare = false});

  /// Inside a capsule that already draws the white ground.
  final bool bare;

  static IconData iconOf(LookMode m) => switch (m) {
    LookMode.auto => AppIcons.circleHalf,
    LookMode.light => AppIcons.sun,
    LookMode.night => AppIcons.moon,
    LookMode.device => AppIcons.deviceTablet,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final mode = ref.watch(lookModeProvider);
    String name(LookMode m) => switch (m) {
      LookMode.auto => l.lookAuto,
      LookMode.light => l.lookLight,
      LookMode.night => l.lookNight,
      LookMode.device => l.lookDevice,
    };
    String hint(LookMode m) => switch (m) {
      LookMode.auto => l.lookAutoHint,
      LookMode.device => l.lookDeviceHint,
      LookMode.light => l.lookLightHint,
      LookMode.night => l.lookNightHint,
    };
    return AppMenu(
      items: [
        for (final m in LookMode.values)
          AppMenuItem(
            label: name(m),
            hint: hint(m),
            icon: iconOf(m),
            checked: m == mode,
            onTap: () => ref.read(lookModeProvider.notifier).set(m),
          ),
      ],
      builder: (context, toggle) => RoundIconButton(
        icon: iconOf(mode),
        bare: bare,
        tooltip: '${l.lookTitle} · ${name(mode)}',
        onPressed: toggle,
      ),
    );
  }
}

/// Ivory or night: automatic by the hour, like the device, or by hand
/// (asked by Amar on 21 December 2026).
class _LookToggle extends ConsumerWidget {
  const _LookToggle();

  static const compact = false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final mode = ref.watch(lookModeProvider);
    final toggle = Segmented<LookMode>(
      value: mode,
      iconsOnly: compact,
      onChanged: (m) => ref.read(lookModeProvider.notifier).set(m),
      segments: [
        Segment(LookMode.auto, l.lookAuto, icon: AppIcons.circleHalf),
        Segment(LookMode.light, l.lookLight, icon: AppIcons.sun),
        Segment(LookMode.night, l.lookNight, icon: AppIcons.moon),
        Segment(LookMode.device, l.lookDevice, icon: AppIcons.deviceTablet),
      ],
    );
    if (compact) return toggle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.lookTitle, style: Theme.of(context).textTheme.titleMedium),
        const Padding(padding: EdgeInsets.only(top: 6)),
        toggle,
        const Padding(padding: EdgeInsets.only(top: 9.5)),
        Text(switch (mode) {
          LookMode.auto => l.lookAutoHint,
          LookMode.device => l.lookDeviceHint,
          LookMode.light => l.lookLightHint,
          LookMode.night => l.lookNightHint,
        }, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Names stored by the office accounts ("Monsieur le Ministre",
/// "Secrétariat") shown in the interface language.
String officeName(AppLocalizations l, String name) => switch (name) {
  'Monsieur le Ministre' => l.ministerAddress,
  'Secrétariat' => l.roleSecretariat,
  'Secrétariat du SG' => l.roleSgSecretariat,
  'Super-administrateur' => roleName(l, Role.superAdmin),
  _ => name,
};

String roleName(AppLocalizations l, Role r) => switch (r) {
  Role.minister => l.roleMinister,
  Role.secretariat => l.roleSecretariat,
  Role.reception => l.roleReception,
  Role.secretaryGeneral => l.roleSecretaryGeneral,
  Role.sgSecretariat => l.roleSgSecretariat,
  Role.director => l.roleDirector,
  Role.deputyDirector => l.roleDeputyDirector,
  Role.adviser => l.roleAdviser,
  Role.chargeDeMission => l.roleChargeDeMission,
  Role.superAdmin => l.roleSuperAdmin,
  Role.wallScreen => l.roleWallScreen,
  Role.cabinetDirector => l.roleCabinetDirector,
};

/// Small rounded status label ("Visible", "Tablette").
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this._color,
    this.icon,
    this.filled = false,
    this.plain = false,
    this.gap = 6,
    this.wash = .12,
  });

  /// How strong its colour is behind the word.
  final double wash;

  /// Between the icon and the word.
  final double gap;

  /// A fact rather than a state: black on grey.
  final bool plain;

  final String label;
  final Color? _color;
  Color get color => _color ?? Palette.gold;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 26),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: plain ? Palette.innerHigh : Palette.soft(color, wash),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            if (icon == AppIconsFill.circle)
              // A lamp: its colour is the message, the word says the rest.
              DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                child: const SizedBox.square(dimension: 7),
              )
            else
              Icon(icon, size: 15, color: plain ? Palette.text : color),
            Padding(padding: EdgeInsetsDirectional.only(end: gap)),
          ],
          Flexible(
            child: Seat(
              upright: 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: plain ? Palette.text : color,
                  // Only figures line up: letters keep their own hyphen.
                  fontFeatures: plain && !label.contains(RegExp('[a-zà-ÿ]'))
                      ? const [FontFeature.tabularFigures()]
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A list under a bar that stays in place (tabs, sections): the page title
/// keeps its size while it scrolls, so it never fades over that bar.
class UnderBar extends StatelessWidget {
  const UnderBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (_) => true,
        child: child,
      );
}

/// Rounded search field used above lists.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.width = 380,
    this.autofocus = false,
    this.onWhite = false,
    this.tall = false,
    this.trim = 0,
  });

  /// How much less high than the finger's 48 its capsule is drawn, above and
  /// below.
  final double trim;

  /// The search a whole page is made for: 48 high, words a size up.
  final bool tall;

  /// Inside a white box or sheet: the field is grey instead of white.
  final bool onWhite;
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final double width;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        // Beside a switch, on the one line of a phone on its side.
        maxWidth: width.isFinite && isLowScreen(context) && width > 280
            ? 280
            : width,
      ),
      // Apple's search field: a capsule 44 high, white with a hairline on
      // the grey page, grey on a white sheet, never a shadow.
      child: Bleed(
        vertical: tall ? trim : 2,
        child: TextField(
          controller: controller,
          autofocus: autofocus,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          // One height for Latin and Arabic letters.
          style: TextStyle(
            fontSize: tall ? 16 : 15,
            height: 1.21,
            fontWeight: FontWeight.w400,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            hintMaxLines: 1,
            hintStyle: TextStyle(
              overflow: TextOverflow.fade,
              fontSize: tall ? 16 : 15,
              height: 1.21,
              fontWeight: FontWeight.w400,
              color: onWhite ? Palette.muted : Palette.placeholder,
            ),
            prefixIcon: Padding(
              padding: EdgeInsetsDirectional.only(start: 15, end: tall ? 5 : 7),
              child: Icon(AppIcons.magnifyingGlass, size: tall ? 20 : 18),
            ),
            // Blue while one types, like the edge.
            prefixIconColor: WidgetStateColor.resolveWith(
              (s) => s.contains(WidgetState.focused)
                  ? Palette.link
                  : Palette.muted,
            ),
            prefixIconConstraints: const BoxConstraints(minHeight: 48),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .clearButtonTooltip,
                    icon: Icon(
                      AppIconsFill.xCircle,
                      size: 20,
                      color: Palette.muted,
                    ),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  ),
            fillColor: onWhite
                ? Palette.innerHigh
                : Scheme.current.isDark
                ? Palette.inner
                : Palette.card,
            hoverColor: Colors.transparent,
            contentPadding: EdgeInsetsDirectional.fromSTEB(
              0,
              isRoomyScreen(context) ? (tall ? 11.5 : 12) : 13,
              controller.text.isEmpty ? 14 : 0,
              isRoomyScreen(context) ? (tall ? 11.5 : 12) : 13,
            ),
            border: _searchEdge(
              onWhite ? Colors.transparent : Palette.edge,
              tall ? trim : 2,
            ),
            enabledBorder: _searchEdge(
              onWhite ? Colors.transparent : Palette.edge,
              tall ? trim : 2,
            ),
            focusedBorder: _searchEdge(Palette.link, tall ? trim : 2, 1.6),
          ),
        ),
      ),
    );
  }

  static OutlineInputBorder _searchEdge(Color c, double trim, [double w = 1]) =>
      _SlimBorder(
        trim: trim,
        borderRadius: BorderRadius.circular(Radii.chip),
        borderSide: BorderSide(color: c, width: w),
      );
}

/// A capsule drawn less high than its field, which keeps 48 for the finger.
class _SlimBorder extends OutlineInputBorder {
  const _SlimBorder({required this.trim, super.borderSide, super.borderRadius});

  /// Left out above and below.
  final double trim;

  Rect _slim(Rect r) =>
      Rect.fromLTRB(r.left, r.top + trim, r.right, r.bottom - trim);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      super.getOuterPath(_slim(rect), textDirection: textDirection);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      super.getInnerPath(_slim(rect), textDirection: textDirection);

  // The colour inside stops at the line, never beyond it.
  @override
  void paintInterior(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    TextDirection? textDirection,
  }) => super.paintInterior(
    canvas,
    _slim(rect),
    paint,
    textDirection: textDirection,
  );

  // Without these the line would jump to the full height while it turns blue.
  @override
  _SlimBorder scale(double t) => _SlimBorder(
    trim: trim,
    borderSide: borderSide.scale(t),
    borderRadius: borderRadius * t,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is _SlimBorder
      ? _SlimBorder(
          trim: trim,
          borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
          borderRadius: BorderRadius.lerp(a.borderRadius, borderRadius, t)!,
        )
      : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is _SlimBorder ? b.lerpFrom(this, t) : super.lerpTo(b, t);

  @override
  bool operator ==(Object other) =>
      other is _SlimBorder &&
      other.trim == trim &&
      other.borderSide == borderSide &&
      other.borderRadius == borderRadius;

  @override
  int get hashCode => Object.hash(trim, borderSide, borderRadius);

  @override
  _SlimBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => _SlimBorder(
    trim: trim,
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
  );

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) => super.paint(
    canvas,
    _slim(rect),
    gapStart: gapStart,
    gapExtent: gapExtent,
    gapPercentage: gapPercentage,
    textDirection: textDirection,
  );
}

/// Long lists on any screen: the first [pageSize] items, then a "show
/// more" button that adds the next ones, so a phone never loads hundreds
/// of cards at once.
class ShowMore<T> extends StatefulWidget {
  const ShowMore({
    super.key,
    required this.items,
    required this.builder,
    this.pageSize = 10,
    this.keyOf,
    this.perItem = 1,
    this.total,
    this.box = false,
    this.inset = 17,
    this.airy = false,
  });

  /// Beside « Show more ».
  final double inset;

  /// A little more room above « show more », for tall cards.
  final bool airy;

  /// The items are the rows of one white box, split by hairlines.
  final bool box;

  /// How many things one item stands for (a row of two), and how many
  /// there are in all: what « Show more » counts.
  final int perItem;
  final int? total;
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) builder;
  final int pageSize;

  /// A stable id per item: when given, items that leave fold away and new
  /// ones unfold (AnimatedItems) instead of jumping.
  final Object Function(T item)? keyOf;

  @override
  State<ShowMore<T>> createState() => _ShowMoreState<T>();
}

class _ShowMoreState<T> extends State<ShowMore<T>> {
  late int _shown = widget.pageSize;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = widget.items;
    final n = _shown.clamp(0, items.length);
    final rest = (widget.total ?? items.length) - n * widget.perItem;
    if (widget.box) {
      if (n == 0) return const SizedBox.shrink();
      return Container(
        decoration: cardDecoration(context),
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: BoxLevel(
          level: BoxLevel.of(context) + 1,
          rows: true,
          child: Builder(
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < n; i++)
                  Hairline(
                    shown: i > 0,
                    child: widget.builder(context, items[i], i),
                  ),
                if (rest > 0)
                  Hairline(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: _more(l, rest),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.keyOf case final keyOf?)
          AnimatedItems(
            children: [
              for (var i = 0; i < n; i++)
                KeyedSubtree(
                  key: ValueKey(keyOf(items[i])),
                  child: widget.builder(context, items[i], i),
                ),
            ],
          )
        else
          for (var i = 0; i < n; i++) widget.builder(context, items[i], i),
        if (rest > 0)
          Padding(
            padding: EdgeInsets.fromLTRB(
              widget.inset,
              widget.inset == 17 && !widget.airy ? 4 : 7,
              widget.inset,
              widget.inset != 17
                  ? 12
                  : widget.airy
                  ? (isRoomyScreen(context) ? 17.2 : 13.5)
                  : 14,
            ),
            child: Center(child: _more(l, rest)),
          ),
      ],
    );
  }

  Widget _more(AppLocalizations l, int rest) => PillButton(
    expand: true,
    label: l.showMore(math.min(rest, widget.pageSize * widget.perItem)),
    kind: PillKind.outline,
    height: 48,
    onPressed: () => setState(() => _shown += widget.pageSize),
  );
}

/// The rows of a white list box: one column on a phone, two where the page
/// is wide, each cell under its own hairline. Long lists open little by
/// little.
class RowGrid extends StatelessWidget {
  const RowGrid({
    super.key,
    required this.children,
    this.pageSize = 24,
    this.columns = 2,
  });
  final List<Widget> children;
  final int pageSize;

  /// At most, where there is room.
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cols = box.maxWidth >= 700 ? columns : 1;
      final n = children.length;
      return ShowMore<int>(
        key: ValueKey(cols),
        items: [for (var i = 0; i < n; i += cols) i],
        pageSize: (pageSize / cols).ceil(),
        perItem: cols,
        total: n,
        builder: (context, i, row) => cols == 1
            ? GroupedItem(index: i, child: children[i])
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var c = i; c < i + cols; c++)
                    Expanded(
                      child: c < n
                          ? GroupedItem(index: row, child: children[c])
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
      );
    },
  );
}

/// A window with a form: its title and ✕ on top, the fields in white on
/// Apple's grouped grey, and the buttons always in reach below.
class FormDialog extends StatelessWidget {
  /// The main button of a window carries its word alone, as on Apple's
  /// sheets.
  static Widget _plain(Widget a, bool many) => a is PillButton
      ? PillButton(
          label: a.label,
          kind: a.kind,
          icon: a.kind == PillKind.gold ? null : a.icon,
          height: many ? 48 : 52,
          onPressed: a.onPressed,
          busy: a.busy,
          expand: true,
        )
      : a;

  const FormDialog({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.actions = const [],
    this.maxWidth = 560,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneWidth(context);
    final side = phone ? Space.m : 25.0;
    // The ✕ is the way out: no « Annuler » nor « Fermer » below.
    final l = AppLocalizations.of(context);
    final actions = [
      for (final a in this.actions.map(
        (a) => _plain(a, this.actions.length > 3),
      ))
        if (!(a is PillButton &&
            a.kind != PillKind.gold &&
            (a.label == l.close ||
                (a.label == l.cancel && this.actions.length > 1))))
          a,
    ];
    return SheetFrame(
      maxWidth: maxWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(title: title),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                side,
                8,
                side,
                phone
                    ? (actions.isEmpty ? Space.l : 18)
                    : (actions.isEmpty ? 21 : 20),
              ),
              // Words one writes: a size above the ones one reads.
              child: Theme(
                data: Theme.of(context).copyWith(
                  textTheme: Theme.of(context).textTheme.copyWith(
                    bodyLarge: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(fontSize: 16),
                  ),
                ),
                child: child,
              ),
            ),
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(
                side,
                phone ? 8 : 10,
                side,
                phone ? 14 : 25,
              ),
              // The buttons share the width and stay in reach of the thumb,
              // always visible under the scrolling form.
              child: QuietButtons(
                child: actions.length > 2
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: Space.s,
                        children: actions,
                      )
                    : Row(
                        spacing: 10,
                        children: [for (final a in actions) Expanded(child: a)],
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Mauritania writes Western digits, also in Arabic text: "١٩:١٦" → "19:16".
String latinDigits(String s) {
  const eastern = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final r in s.runes) {
    final i = eastern.indexOf(String.fromCharCode(r));
    b.write(i >= 0 ? '$i' : String.fromCharCode(r));
  }
  return b.toString();
}

/// The sidebar's destinations. When they outgrow the window they scroll,
/// with the gold rail beside them and soft fades at the cut edges.
class _NavList extends StatefulWidget {
  const _NavList({
    required this.dests,
    required this.selected,
    this.rail = false,
  });
  final List<NavDest> dests;
  final int selected;
  final bool rail;

  @override
  State<_NavList> createState() => _NavListState();
}

class _NavListState extends State<_NavList> {
  /// Each page builds its own shell, so the sidebar's scroll offset is
  /// kept here: switching pages leaves the list where the user left it.
  static double _savedOffset = 0;

  final _scroll = ScrollController(initialScrollOffset: _savedOffset);
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_keepOffset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealSelected();
    });
  }

  @override
  void didUpdateWidget(_NavList old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
    }
  }

  /// Reached from elsewhere (a home card, the back arrow), the current
  /// page's entry may sit outside the visible part: bring it in, no jump
  /// when it is already shown.
  void _revealSelected() {
    final ctx = _selectedKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 220),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    ).then((_) {
      if (!mounted) return;
      final c = _selectedKey.currentContext;
      if (c == null) return;
      Scrollable.ensureVisible(
        c,
        duration: const Duration(milliseconds: 220),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  void _keepOffset() {
    if (_scroll.hasClients) _savedOffset = _scroll.offset;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: ScrollConfiguration(
        // The rail is too narrow for a thumb beside its icons.
        behavior: ScrollConfiguration.of(context)
            .copyWith(scrollbars: !widget.rail),
        child: ListView(
          controller: _scroll,
          padding: EdgeInsets.zero,
          children: [
            for (var i = 0; i < widget.dests.length; i++) ...[
              if (i > 0 && widget.dests[i].group != widget.dests[i - 1].group)
                widget.rail
                    ? const _RailDivider()
                    : _GroupHeader(widget.dests[i].group),
              if (widget.rail)
                _RailItem(
                  key: i == widget.selected ? _selectedKey : null,
                  dest: widget.dests[i],
                  selected: i == widget.selected,
                )
              else
                _NavItem(
                  tall: widget.dests.every(
                    (d) => d.group == widget.dests.first.group,
                  ),
                  key: i == widget.selected ? _selectedKey : null,
                  dest: widget.dests[i],
                  selected: i == widget.selected,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A section title in the sidebar: small, spaced, quiet.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.group);
  final NavGroup group;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(
      10,
      16,
      14,
      8 + lineDrift(context, const [(11, 1.4)]),
    ),
    child: Text(
      navGroupName(AppLocalizations.of(context), group).toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        height: 1.4,
        letterSpacing: MediaQuery.textScalerOf(context).scale(11) * .1,
        fontWeight: FontWeight.w700,
        color: Palette.muted,
      ),
    ),
  );
}

class _RailDivider extends StatelessWidget {
  const _RailDivider();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: Space.s),
      width: 24,
      height: 1,
      color: Palette.gold.withValues(alpha: .3),
    ),
  );
}

/// One icon of the folded sidebar: label in a tooltip, counter as a
/// small ringed badge on the icon.
class _RailItem extends ConsumerWidget {
  const _RailItem({super.key, required this.dest, required this.selected});
  final NavDest dest;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(navCountsProvider.select((m) => m[dest.path]));
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Tooltip(
        message: dest.label,
        preferBelow: false,
        waitDuration: const Duration(milliseconds: 250),
        child: Semantics(
          button: true,
          selected: selected,
          label: dest.label,
          excludeSemantics: true,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              hoverColor: Palette.text.withValues(alpha: .04),
              onTap: () => GoRouter.of(context).go(dest.path),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: selected ? Palette.innerHigh : Colors.transparent,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    ToneIcon(
                      dest.selectedIcon,
                      toneOfPage(dest.path),
                      size: 30,
                    ),
                    if (count != null && count.count > 0)
                      PositionedDirectional(
                        top: 4,
                        end: 4,
                        child: NavBadge(count: count, compact: true),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back to the previous screen, shown once there is one.
class _BackArrow extends StatelessWidget {
  const _BackArrow();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: navHistory,
    builder: (context, _) {
      if (!navHistory.canGoBack) return const SizedBox.shrink();
      final rtl = Localizations.localeOf(context).languageCode == 'ar';
      final roomy = isRoomyScreen(context);
      return Padding(
        padding: EdgeInsetsDirectional.only(end: roomy ? 14 : 12),
        child: Bleed(
          start: roomy ? 0 : 2,
          child: Pressable(
            radius: 999,
            semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: navHistory.back,
            child: Container(
              width: roomy ? 50 : 44,
              height: roomy ? 50 : 44,
              margin: EdgeInsets.all(roomy ? 0 : 2),
              decoration: floatDecoration(),
              child: Icon(
                rtl ? AppIcons.caretRight : AppIcons.caretLeft,
                size: 20,
                color: Palette.text,
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Five quick taps show or hide the smoothness meter.
class MeterTap extends StatelessWidget {
  const MeterTap({super.key, required this.child});
  final Widget child;

  static var _taps = 0;
  static var _lastTap = DateTime(0);

  static void _tap() {
    final now = DateTime.now();
    _taps = now.difference(_lastTap) < const Duration(seconds: 1)
        ? _taps + 1
        : 1;
    _lastTap = now;
    if (_taps >= 5) {
      _taps = 0;
      frameMeterOn.value = !frameMeterOn.value;
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: _tap,
    child: child,
  );
}

/// A page keeps one colour everywhere: its menu entry, its box on
/// the home and its titles.
BoxTone toneOfPage(String path) => switch (path) {
  '/agenda' || '/brief' || '/programme' || '/protocol' => BoxTone.agenda,
  '/visitors' || '/wall' => BoxTone.waiting,
  '/folders' || '/speeches' => BoxTone.folders,
  '/instructions' || '/decide' => BoxTone.instructions,
  '/calls' || '/admin/protocol' => BoxTone.done,
  '/summons' || '/performance' || '/admin/directory' => BoxTone.progress,
  '/audiences' || '/meetings' || '/directory' || '/me' => BoxTone.people,
  '/organs' ||
  '/admin/organs' ||
  '/admin/visitor-categories' => BoxTone.waiting,
  _ => BoxTone.past,
};

/// One page in the phone menu: a tinted tile with its icon and name.
Widget _menuGrid(List<NavDest> dests, String here) => LayoutBuilder(
  builder: (context, box) {
    // Three per row on phones (an app-home grid), so the whole menu
    // fits on about one screen; two when very narrow or large text.
    final cols =
        box.maxWidth >= 300 && MediaQuery.textScalerOf(context).scale(1) <= 1.3
        ? 3
        : 2;
    return Column(
      spacing: Space.s,
      children: [
        for (var i = 0; i < dests.length; i += cols)
          // The tiles of a row are as tall as the tallest.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.s,
              children: [
                for (var c = i; c < i + cols; c++)
                  Expanded(
                    child: c < dests.length
                        ? _MenuTile(
                            dest: dests[c],
                            selected: dests[c].path == here,
                            tone: toneOfPage(dests[c].path),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  },
);

class _MenuTile extends ConsumerWidget {
  const _MenuTile({
    required this.dest,
    required this.selected,
    required this.tone,
  });

  final NavDest dest;
  final bool selected;
  final BoxTone tone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final count = ref.watch(navCountsProvider.select((m) => m[dest.path]));
    return Pressable(
      radius: cardRadius(context, 20),
      semanticLabel: dest.label,
      onTap: () {
        final router = GoRouter.of(context);
        Navigator.of(context).pop();
        router.go(dest.path);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        // At least 88 px; grows with large system text instead of clipping.
        constraints: const BoxConstraints(minHeight: 93),
        padding: const EdgeInsets.fromLTRB(Space.xs, 15, Space.xs, 11),
        decoration: cardDecoration(context)
            .copyWith(color: selected ? Palette.innerHigh : null),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ToneIcon(dest.selectedIcon, tone, size: 44),
                if (count != null && count.count > 0)
                  PositionedDirectional(
                    top: -7,
                    end: -10,
                    child: NavBadge(count: count, compact: true, big: true),
                  ),
              ],
            ),
            const SizedBox(height: Space.s),
            Text(
              dest.label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: text.labelLarge?.copyWith(
                fontSize: 13,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: Palette.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How many things wait behind a page: gold, or red when one is urgent.
class NavBadge extends StatelessWidget {
  const NavBadge({
    super.key,
    required this.count,
    this.compact = false,
    this.big = false,
  });

  /// On a tile of the menu.
  final bool big;
  final NavCount count;

  /// Smaller, ringed, to sit on a tab icon.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    // Tab icons: a small red counter (mockups). Sidebar: a quiet grey
    // pill, red-tinted only when something is urgent.
    final fill = compact
        ? Palette.redFill
        : (count.urgent ? Palette.urgentSoft : Palette.innerHigh);
    final ink = compact
        ? Palette.onRed
        : (count.urgent ? Palette.urgent : Palette.muted);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      // Never from scale 0: a flat transform breaks the semantics tree.
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: .6, end: 1.0).animate(a),
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey(count),
        constraints: BoxConstraints(minWidth: big ? 20 : (compact ? 18 : 26)),
        height: big ? 20 : (compact ? 18 : 22),
        padding: EdgeInsets.symmetric(horizontal: compact ? 5 : 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          count.count > 99 ? '99+' : '${count.count}',
          style: TextStyle(
            fontSize: big ? 12 : (compact ? 11 : 13),
            height: 1,
            fontWeight: compact && !big ? FontWeight.w700 : FontWeight.w600,
            color: ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => Container(
    width: 9,
    height: 9,
    decoration: BoxDecoration(
      color: Palette.gold,
      shape: BoxShape.circle,
      border: Border.all(color: Palette.night, width: 1.5),
    ),
  );
}

/// Whether [path] is a page of the signed-in person, whatever their menu
/// shows: a module that is off, or not theirs, has none.
bool pageShown(WidgetRef ref, AppLocalizations l, String path) =>
    path == '/decide' ||
    navFor(
      l,
      ref.read(currentUserProvider).value?.role,
      off: ref.read(modulesOffProvider),
      entrusted: ref.read(entrustedPagesProvider),
    ).any((d) => d.path == path);
