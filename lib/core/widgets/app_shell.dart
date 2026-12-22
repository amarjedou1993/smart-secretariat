import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
import '../../l10n/app_localizations.dart';
import '../frame_meter.dart';
import '../nav_history.dart';
import '../theme/daylight.dart';
import '../theme/phosphor.dart';
import '../theme/tokens.dart';
import 'animated_items.dart';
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
}) => [
  for (final d
      in (simple && (role?.isPrincipal ?? false))
          ? _navSimple(l, role!, off)
          : _navAll(l, role, entrusted))
    if (!off.contains(AppModule.ofPath(d.path))) d,
];

/// True when this account sees the minister's simple mode: a principal
/// who has not asked for « Tout afficher ».
bool simpleNavOf(WidgetRef ref, Role? role) =>
    (role?.isPrincipal ?? false) && !ref.watch(principalFullNavProvider);

/// The minister's and SG's simple mode: what is happening now, what waits
/// for their decision, whom to call; the rest is the secretariat's work.
List<NavDest> _navSimple(AppLocalizations l, Role role, Set<AppModule> off) => [
  NavDest(
    '/',
    PhosphorIconsBold.squaresFour,
    PhosphorIconsFill.squaresFour,
    l.navNow,
  ),
  NavDest(
    '/decide',
    PhosphorIconsBold.tray,
    PhosphorIconsFill.tray,
    l.navDecide,
  ),
  if (canPlaceCalls(role) && !off.contains(AppModule.calls))
    NavDest(
      '/calls',
      PhosphorIconsBold.phone,
      PhosphorIconsFill.phone,
      l.navCalls,
    )
  else if (role.canSummon)
    NavDest(
      '/summons',
      PhosphorIconsBold.megaphoneSimple,
      PhosphorIconsFill.megaphoneSimple,
      l.navSummons,
    ),
  if (role == Role.secretaryGeneral)
    NavDest(
      '/me',
      PhosphorIconsBold.userCircle,
      PhosphorIconsFill.userCircle,
      l.navMySpace,
    ),
  NavDest(
    '/agenda',
    PhosphorIconsBold.calendarBlank,
    PhosphorIconsFill.calendarBlank,
    l.navAgenda,
    group: NavGroup.cabinet,
  ),
  NavDest(
    '/speeches',
    PhosphorIconsBold.microphoneStage,
    PhosphorIconsFill.microphoneStage,
    l.navSpeeches,
    group: NavGroup.cabinet,
  ),
  NavDest(
    '/brief',
    PhosphorIconsBold.sunHorizon,
    PhosphorIconsFill.sunHorizon,
    l.navBrief,
    group: NavGroup.cabinet,
  ),
  NavDest(
    '/directory',
    PhosphorIconsBold.usersThree,
    PhosphorIconsFill.usersThree,
    l.navDirectory,
    group: NavGroup.resources,
  ),
];

List<NavDest> _navAll(AppLocalizations l, Role? role, Set<String> entrusted) =>
    [
      if (role?.onlyMySpace ?? false)
        NavDest(
          '/',
          PhosphorIconsBold.userCircle,
          PhosphorIconsFill.userCircle,
          l.navMySpace,
        )
      else
        NavDest(
          '/',
          PhosphorIconsBold.squaresFour,
          PhosphorIconsFill.squaresFour,
          l.navHome,
        ),
      if (role == Role.secretaryGeneral)
        NavDest(
          '/me',
          PhosphorIconsBold.userCircle,
          PhosphorIconsFill.userCircle,
          l.navMySpace,
        ),
      if (role?.handlesAudiences ?? false)
        NavDest(
          '/brief',
          PhosphorIconsBold.sunHorizon,
          PhosphorIconsFill.sunHorizon,
          l.navBrief,
        ),
      if (role?.seesAgenda ?? false)
        NavDest(
          '/agenda',
          PhosphorIconsBold.calendarBlank,
          PhosphorIconsFill.calendarBlank,
          l.navAgenda,
          group: NavGroup.cabinet,
        ),
      if (entrusted.contains('/programme'))
        NavDest(
          '/programme',
          PhosphorIconsBold.calendarBlank,
          PhosphorIconsFill.calendarBlank,
          l.navAgenda,
          group: NavGroup.cabinet,
        ),
      if ((role?.canManageAgenda ?? false) || entrusted.contains('/speeches'))
        NavDest(
          '/speeches',
          PhosphorIconsBold.microphoneStage,
          PhosphorIconsFill.microphoneStage,
          l.navSpeeches,
          group: NavGroup.cabinet,
        ),
      if (role?.seesVisitors ?? false)
        NavDest(
          '/visitors',
          PhosphorIconsBold.armchair,
          PhosphorIconsFill.armchair,
          l.navVisitors,
          group: NavGroup.cabinet,
          short: l.navVisitorsShort,
        ),
      if (role?.canSummon ?? false)
        NavDest(
          '/summons',
          PhosphorIconsBold.megaphoneSimple,
          PhosphorIconsFill.megaphoneSimple,
          l.navSummons,
          group: NavGroup.cabinet,
        ),
      if (role?.handlesAudiences ?? false)
        NavDest(
          '/audiences',
          PhosphorIconsBold.handWaving,
          PhosphorIconsFill.handWaving,
          l.navAudiences,
          group: NavGroup.cabinet,
        ),
      if (role != null && canPlaceCalls(role))
        NavDest(
          '/calls',
          PhosphorIconsBold.phone,
          PhosphorIconsFill.phone,
          l.navCalls,
          group: NavGroup.cabinet,
        ),
      if (role?.handlesAudiences ?? false)
        NavDest(
          '/folders',
          PhosphorIconsBold.signature,
          PhosphorIconsFill.signature,
          l.navFolders,
          group: NavGroup.follow,
          short: l.navFoldersShort,
        ),
      if (role?.handlesAudiences ?? false)
        NavDest(
          '/performance',
          PhosphorIconsBold.chartBar,
          PhosphorIconsFill.chartBar,
          l.navPerformance,
          group: NavGroup.follow,
        ),
      if (role?.handlesAudiences ?? false)
        NavDest(
          '/meetings',
          PhosphorIconsBold.usersFour,
          PhosphorIconsFill.usersFour,
          l.navMeetings,
          group: NavGroup.follow,
        ),
      if (role?.handlesAudiences ?? false)
        NavDest(
          '/instructions',
          PhosphorIconsBold.clipboardText,
          PhosphorIconsFill.clipboardText,
          l.navInstructions,
          group: NavGroup.follow,
        ),
      if (role?.seesDirectory ?? true)
        NavDest(
          '/directory',
          PhosphorIconsBold.usersThree,
          PhosphorIconsFill.usersThree,
          l.navDirectory,
          group: NavGroup.resources,
        ),
      if (role?.canManageDirectory ?? false)
        NavDest(
          '/admin/directory',
          PhosphorIconsBold.notePencil,
          PhosphorIconsFill.notePencil,
          l.navManageDirectory,
          group: NavGroup.resources,
        ),
      if (role?.canManageDirectory ?? false)
        NavDest(
          '/admin/organs',
          PhosphorIconsBold.buildings,
          PhosphorIconsFill.buildings,
          l.navOrgans,
          group: NavGroup.resources,
        ),
      // The protocol calendar, read-only, for those who keep the agenda (the
      // super-admin edits it under Administration).
      if ((role?.seesAgenda ?? false) && role != Role.superAdmin)
        NavDest(
          '/protocol',
          PhosphorIconsBold.calendarStar,
          PhosphorIconsFill.calendarStar,
          l.protocolCalendar,
          group: NavGroup.resources,
        ),
      if ((role?.canReceiveVisitors ?? false) || role == Role.superAdmin)
        NavDest(
          '/wall',
          PhosphorIconsBold.television,
          PhosphorIconsFill.television,
          l.navWall,
          group: NavGroup.resources,
        ),
      if (role?.canManageVisitorCategories ?? false)
        NavDest(
          '/admin/visitor-categories',
          PhosphorIconsBold.identificationBadge,
          PhosphorIconsFill.identificationBadge,
          l.navVisitorCategories,
          group: NavGroup.admin,
        ),
      if (role == Role.superAdmin)
        NavDest(
          '/admin/accounts',
          PhosphorIconsBold.shieldCheck,
          PhosphorIconsFill.shieldCheck,
          l.navAccounts,
          group: NavGroup.admin,
          short: l.navAccountsShort,
        ),
      if (role == Role.superAdmin)
        NavDest(
          '/admin/devices',
          PhosphorIconsBold.deviceTablet,
          PhosphorIconsFill.deviceTablet,
          l.navDevices,
          group: NavGroup.admin,
        ),
      if (role == Role.superAdmin)
        NavDest(
          '/admin/audit',
          PhosphorIconsBold.clockCounterClockwise,
          PhosphorIconsFill.clockCounterClockwise,
          l.navAudit,
          group: NavGroup.admin,
        ),
      if (role == Role.superAdmin)
        NavDest(
          '/admin/protocol',
          PhosphorIconsBold.calendarStar,
          PhosphorIconsFill.calendarStar,
          l.protocolCalendar,
          group: NavGroup.admin,
        ),
      if (role == Role.superAdmin)
        NavDest(
          '/admin/settings',
          PhosphorIconsBold.gearSix,
          PhosphorIconsFill.gearSix,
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
                              _BottomNav._barHeight +
                              8,
                        ),
                      ),
                      child: _BarInsetScope(
                        child: SafeArea(bottom: false, child: page),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _BottomNav(dests: dests, selected: selected),
                  ),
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
    final icon = full
        ? PhosphorIconsBold.squaresFour
        : PhosphorIconsBold.dotsNine;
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
            Icon(icon, size: 20, color: Palette.gold),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge?.copyWith(color: Palette.gold),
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DaylightBackground(
        clock: ref.watch(clockProvider),
        child: Row(
          children: [
            _Sidebar(dests: dests, selected: selected),
            Expanded(child: _FrameScope(wide: true, child: child)),
          ],
        ),
      ),
    );
  }
}

/// Space to leave under the last item of a page's scroll view: the
/// device's own inset, the phone tab bar when there is one, and a breath.
/// Works from the screen's own context (above [AppShell], where the tab
/// bar is not yet in the padding) and from inside it.
double pageEndPadding(BuildContext context) {
  final inside =
      context.dependOnInheritedWidgetOfExactType<_BarInsetScope>() != null;
  final phoneBar =
      !inside && MediaQuery.sizeOf(context).width < NavFrame.wideWidth;
  return MediaQuery.paddingOf(context).bottom +
      (phoneBar ? _BottomNav._barHeight + 8 : 0) +
      Space.xl;
}

/// Marks the part of a phone page whose padding already holds the tab bar.
class _BarInsetScope extends InheritedWidget {
  const _BarInsetScope({required super.child});

  @override
  bool updateShouldNotify(_BarInsetScope old) => false;
}

class _FrameScope extends InheritedWidget {
  const _FrameScope({required this.wide, required super.child});
  final bool wide;

  @override
  bool updateShouldNotify(_FrameScope old) => old.wide != wide;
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
  });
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
        height: 1.15,
        fontWeight: FontWeight.w700,
        letterSpacing: rtl ? null : -.6,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const _BackArrow(),
            Expanded(
              child: AnimatedOpacity(
                duration: motion,
                opacity: folded ? 1 : 0,
                child: ExcludeSemantics(
                  child: folded ? heading(16) : const SizedBox(height: 24),
                ),
              ),
            ),
            const HeaderTools(),
            if (action != null) ...[
              const SizedBox(width: Space.s),
              Semantics(
                button: true,
                enabled: action!.onPressed != null,
                label: action!.label,
                excludeSemantics: true,
                onTap: action!.onPressed,
                child: Tooltip(
                  message: action!.label,
                  child: SizedBox.square(
                    dimension: 48,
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
            ],
          ],
        ),
        AnimatedSize(
          duration: motion,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: folded
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.xs,
                    Space.s,
                    Space.xs,
                    0,
                  ),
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
  });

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
    final phone = compact && tonedTitles(context) && isPhoneWidth(context);
    final pad = phone ? Space.m : (compact ? 20.0 : Space.xl);
    // Phones: a page's single main action is a round button on the top
    // line; several stay a row of buttons under the title.
    final pills = widget.actions.whereType<PillButton>().toList();
    final sole = pills.length == 1 ? pills.first : null;
    final round = phone && sole != null && sole.icon is Icon ? sole : null;
    final actions = [
      for (final a in widget.actions)
        if (a != round) a,
    ];
    const motion = Duration(milliseconds: 220);
    // Long phone titles step down a size so they hold on one line.
    final long = widget.title.characters.length > 16;
    final big = compact
        ? text.displaySmall?.copyWith(fontSize: long ? 24 : 30, height: 1.15)
        : text.displaySmall;
    final small = text.displaySmall?.copyWith(fontSize: 21, height: 1.2);
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, compact ? Space.m : Space.l, pad, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showHeader && phone)
            _PhoneHeader(title: widget.title, folded: folded, action: round)
          else if (widget.showHeader) ...[
            Row(
              crossAxisAlignment: folded
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                const _BackArrow(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: motion,
                        curve: Curves.easeOutCubic,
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
                        const SizedBox(height: Space.xs),
                        Text(
                          widget.subtitle!,
                          style: text.bodyMedium?.copyWith(
                            color: Palette.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Title, day/night and bell only, as in Apple's apps: the
                // clock lives on the home page.
                const HeaderTools(),
              ],
            ),
          ],
          if (actions.isNotEmpty) ...[
            AnimatedContainer(
              duration: motion,
              height: folded ? Space.s : Space.l,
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
            height: phone && !widget.showHeader
                ? 0
                : compact
                ? (folded ? Space.s : Space.m)
                : Space.l,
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

/// Live time (updates every second), full date and the sun arc.
class HeaderClock extends ConsumerWidget {
  const HeaderClock({super.key, this.showDate = true});

  /// False where the page already shows the date (principal home).
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final now = ref.watch(minuteProvider);
    final hhmm = latinDigits(DateFormat.Hm(locale).format(now));
    final date = latinDigits(DateFormat.yMMMMEEEEd(locale).format(now));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SunArc(time: now, semanticLabel: l.sunArcLabel(hhmm), width: 84),
        const SizedBox(width: Space.m),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              hhmm,
              style: TextStyle(
                fontFamily: Fonts.sans,
                fontSize: 30,
                fontWeight: FontWeight.w200,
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
      curve: Curves.easeOutCubic,
      // Boxed: the margin comes out of the same 280 px, so pages keep
      // their width.
      width: collapsed ? _Rail.width : (lookBoxed ? 280 - Space.sm : 280),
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

  Widget _full(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    TextTheme text,
    bool ar,
  ) {
    // The card's own width (boxed: the margin comes out of 280 px), so the
    // rows keep the same inset on both sides.
    final w = lookBoxed ? 280 - Space.sm : 280.0;
    return OverflowBox(
      alignment: AlignmentDirectional.topStart,
      minWidth: w,
      maxWidth: w,
      child: Padding(
        padding: EdgeInsets.fromLTRB(Space.m, Space.l, Space.m, Space.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: Space.s),
              child: Row(
                children: [
                  AppMonogram(size: 40),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            ar ? l.appName : 'Smart Secretariat',
                            style: text.titleLarge,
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
                          style: text.bodySmall?.copyWith(fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  _FoldButton(),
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
              SizedBox(height: Space.m),
            SearchLauncher(),
            SizedBox(height: Space.s),
            OfficeSwitch(),
            SizedBox(height: Space.s),
            Expanded(
              child: _NavList(dests: dests, selected: selected),
            ),
            ModeSwitchLink(),
            SizedBox(height: Space.s),
            // The look moved to the page header, beside the bell (Amar,
            // 21 Dec): the language gets the whole row and its full names.
            _LanguageToggle(),
            SizedBox(height: Space.m),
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
    // A small soft square with the sidebar glyph, as in Apple's apps:
    // quiet beside the brand, still a full thumb to tap.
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
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Palette.inner,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Transform.flip(
                  // The panel side of the glyph sits on the sidebar's side.
                  flipX: (towardsStart == rtl),
                  child: Icon(
                    PhosphorIconsBold.sidebarSimple,
                    size: 18,
                    color: Palette.muted,
                  ),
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
                icon: PhosphorIconsBold.magnifyingGlass,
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
                child: GoldAvatar(initials: user.initials, size: 40),
              ),
              const SizedBox(height: Space.xs),
              _RailButton(
                label: l.signOut,
                icon: PhosphorIconsBold.signOut,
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
  const _NavItem({super.key, required this.dest, required this.selected});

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
            height: ref.watch(surfaceProvider) == Surface.device ? 48 : 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              // Mockup sidebar: the page you're on sits in a soft grey pill.
              color: selected ? Palette.inner : null,
            ),
            child: Row(
              children: [
                // Its page's colour, as in Apple's Settings sidebar.
                ToneIcon(dest.selectedIcon, toneOfPage(dest.path), size: 26),
                const SizedBox(width: 12),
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
                        fontSize: 14,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: Palette.text,
                      ),
                    ),
                  ),
                ),
                if (count != null && count.count > 0) ...[
                  NavBadge(count: count),
                  const SizedBox(width: 8),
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
  const _UserCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider).value;
    if (user == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: boxed(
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
          GoldAvatar(initials: user.initials, size: 40),
          const SizedBox(width: 12),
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
                    style: text.titleMedium?.copyWith(fontSize: 14),
                    maxLines: 1,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    roleName(l, user.role).replaceAll('-', '\u2011'),
                    style: text.bodySmall?.copyWith(
                      fontSize: 13,
                      color: Palette.gold,
                    ),
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: l.signOut,
            icon: Icon(
              PhosphorIconsBold.signOut,
              size: 20,
              color: Palette.muted,
            ),
            onPressed: () {
              Navigator.of(context).maybePop();
              ref.read(authRepositoryProvider).signOut();
            },
          ),
        ],
      ),
    );
  }
}

/// Phone and tablet navigation. The last item opens the account sheet:
/// person, sign-out, language, and the pages that do not fit the bar.
class _BottomNav extends ConsumerWidget {
  const _BottomNav({required this.dests, required this.selected});

  final List<NavDest> dests;
  final int selected;

  static const _barHeight = 64.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider).value;
    final shown = phoneTabsFor(
      dests,
      user?.role,
      simple: simpleNavOf(ref, user?.role),
    );
    final here = dests.isEmpty ? '' : dests[selected].path;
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

    // Airbnb-style tab: icon over label, the active tab in gold with a
    // short bar above it; nothing else competes for attention.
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Mockup: the active tab is the filled icon in ink, no bar.
              AnimatedScale(
                duration: const Duration(milliseconds: 360),
                curve: on ? Curves.easeOutBack : Curves.easeOutCubic,
                scale: on ? 1.08 : 1,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    leading ??
                        Icon(
                          on ? selectedIcon : icon,
                          size: 25,
                          color: on ? Palette.gold : Palette.muted,
                        ),
                    if (count != null && count.count > 0)
                      PositionedDirectional(
                        top: -6,
                        end: -12,
                        child: NavBadge(count: count, compact: true),
                      )
                    else if (dot)
                      const PositionedDirectional(
                        top: -1,
                        end: -1,
                        child: _Dot(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                    color: on ? Palette.gold : Palette.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Solid, not frosted: a blur under the bar re-filters the page on every
    // scroll frame, and at 90 % opacity it barely showed anyway.
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Palette.card,
          border: Border(top: BorderSide(color: Palette.stroke)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: _barHeight,
            child: Row(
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
                  icon: PhosphorIconsBold.list,
                  selectedIcon: PhosphorIconsFill.list,
                  label: l.menu,
                  on: overflowSelected,
                  dot: menuWaits,
                  onTap: () => _openAccountSheet(context, shownPaths, here),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAccountSheet(
    BuildContext context,
    Set<String> shownPaths,
    String here,
  ) => showAppSheet<void>(
    context: context,
    // The page's shade, so the white boxes stand out as they do there.
    backgroundColor: Palette.pageDeep,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      side: BorderSide(color: Palette.stroke),
    ),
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
        void close() => Navigator.of(context).pop();
        return SafeArea(
          // Pulling down at the top closes the menu, like any sheet: the
          // list would otherwise swallow the drag.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Always in view, however far the list is scrolled.
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.m,
                  Space.s,
                  Space.m,
                  Space.s,
                ),
                child: SizedBox(
                  height: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Palette.placeholder.withValues(alpha: .5),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: RoundIconButton(
                          icon: PhosphorIconsBold.x,
                          tooltip: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          onPressed: close,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Flexible(
                child: NotificationListener<OverscrollNotification>(
                  onNotification: (n) {
                    if (n.dragDetails != null &&
                        n.overscroll < -6 &&
                        n.metrics.pixels <= n.metrics.minScrollExtent) {
                      close();
                      return true;
                    }
                    return false;
                  },
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      Space.m,
                      Space.xs,
                      Space.m,
                      Space.l,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _UserCard(),
                        // Simple / full mode first: no scrolling to find it. The
                        // menu stays open and its pages change in place.
                        const _ModeSegments(),
                        SizedBox(height: Space.sm),
                        OfficeSwitch(),
                        if (overflow.isNotEmpty) ...[
                          SizedBox(height: Space.m),
                          // Shortcut tiles, two per row, like an app's home grid.
                          // Boxed look: one box per group of pages.
                          if (lookBoxed) ...[
                            for (final g in NavGroup.values)
                              if (overflow.any((d) => d.group == g))
                                Padding(
                                  padding: EdgeInsets.only(bottom: Space.sm),
                                  child: BoxSection(
                                    heading: GroupTitle(
                                      navGroupName(
                                        AppLocalizations.of(context),
                                        g,
                                      ),
                                    ),
                                    child: _menuGrid(
                                      [
                                        for (final d in overflow)
                                          if (d.group == g) d,
                                      ],
                                      overflow,
                                      here,
                                    ),
                                  ),
                                ),
                          ] else
                            _menuGrid(overflow, overflow, here),
                        ],
                        SizedBox(height: Space.s),
                        const _LookToggle(),
                        const SizedBox(height: Space.m),
                        const _LanguageToggle(),
                        const BuildTag(),
                      ],
                    ),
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
  const _LanguageToggle();

  static const compact = false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Segmented<String>(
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
class HeaderTools extends StatelessWidget {
  const HeaderTools({super.key});

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      LookButton(),
      SizedBox(width: Space.s),
      NoticeBell(),
    ],
  );
}

/// Round header button showing the current look (sun, moon, half or
/// device). A tap opens a small menu of the four choices.
class LookButton extends ConsumerWidget {
  const LookButton({super.key});

  static IconData iconOf(LookMode m) => switch (m) {
    LookMode.auto => PhosphorIconsBold.circleHalf,
    LookMode.light => PhosphorIconsBold.sun,
    LookMode.night => PhosphorIconsBold.moon,
    LookMode.device => PhosphorIconsBold.deviceMobile,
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
    return MenuAnchor(
      alignmentOffset: const Offset(0, Space.s),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(Palette.card),
        side: WidgetStatePropertyAll(BorderSide(color: Palette.border)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.inner),
          ),
        ),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(Space.xs)),
      ),
      menuChildren: [
        for (final m in LookMode.values)
          MenuItemButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              ref.read(lookModeProvider.notifier).set(m);
            },
            leadingIcon: Icon(iconOf(m), size: 20, color: Palette.text),
            trailingIcon: m == mode
                ? Icon(PhosphorIconsBold.check, size: 18, color: Palette.accent)
                : const SizedBox(width: Space.m),
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(Size(260, 52)),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name(m),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: m == mode ? FontWeight.w600 : FontWeight.w500,
                    color: Palette.text,
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    hint(m),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Palette.muted),
                  ),
                ),
              ],
            ),
          ),
      ],
      builder: (context, menu, _) => RoundIconButton(
        icon: iconOf(mode),
        tooltip: '${l.lookTitle} · ${name(mode)}',
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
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
        Segment(LookMode.auto, l.lookAuto, icon: PhosphorIconsBold.circleHalf),
        Segment(LookMode.light, l.lookLight, icon: PhosphorIconsBold.sun),
        Segment(LookMode.night, l.lookNight, icon: PhosphorIconsBold.moon),
        Segment(
          LookMode.device,
          l.lookDevice,
          icon: PhosphorIconsBold.deviceMobile,
        ),
      ],
    );
    if (compact) return toggle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.lookTitle, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Space.s),
        toggle,
        const SizedBox(height: Space.s),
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
  });

  final String label;
  final Color? _color;
  Color get color => _color ?? Palette.gold;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    // The words lean a little toward the page's ink so they keep 4.5:1
    // on their own tint, whatever the hue.
    final ink = Color.lerp(color, Palette.text, .25)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: color.withValues(alpha: filled ? .16 : .12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded search field used above lists.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.width = 380,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: Elevation.card,
        ),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            prefixIcon: Padding(
              padding: EdgeInsetsDirectional.only(start: 8, end: 4),
              child: Icon(
                PhosphorIconsBold.magnifyingGlass,
                color: Palette.gold,
                size: 20,
              ),
            ),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(PhosphorIconsBold.x, size: 18),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  ),
            fillColor: Palette.surfaceHigh,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: BorderSide(color: Palette.stroke),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: BorderSide(color: Palette.gold, width: 1.6),
            ),
          ),
        ),
      ),
    );
  }
}

/// One column of [TableFrame]: header label and relative width.
class TCol {
  const TCol(this.label, {this.flex = 1, this.minWidth = 0, this.end = false});
  final String label;
  final int flex;

  /// Hidden when the table is narrower than this.
  final double minWidth;
  final bool end;
}

/// Glass table with a header row and hairline-separated rows. Cells of
/// columns whose [TCol.minWidth] exceeds the width are dropped.
class TableFrame extends StatefulWidget {
  const TableFrame({
    super.key,
    required this.columns,
    required this.rowCount,
    required this.cell,
    this.onTapRow,
    this.empty,
    this.pageSize = 10,
  });

  final List<TCol> columns;
  final int rowCount;
  final Widget Function(BuildContext context, int row, int col) cell;
  final ValueChanged<int>? onTapRow;
  final Widget? empty;

  /// Rows per page; a pager shows under the table when there are more.
  final int pageSize;

  @override
  State<TableFrame> createState() => _TableFrameState();
}

class _TableFrameState extends State<TableFrame> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final columns = widget.columns;
    final cell = widget.cell;
    final onTapRow = widget.onTapRow;
    final empty = widget.empty;
    final pages = (widget.rowCount / widget.pageSize).ceil();
    // A search can shrink the list under the current page.
    final page = _page.clamp(0, pages == 0 ? 0 : pages - 1);
    final first = page * widget.pageSize;
    final rowCount = (widget.rowCount - first).clamp(0, widget.pageSize);
    return LayoutBuilder(
      builder: (context, box) {
        final visible = [
          for (var i = 0; i < columns.length; i++)
            if (box.maxWidth >= columns[i].minWidth) i,
        ];
        Widget line(List<Widget> cells) => Row(children: cells);
        Widget wrapCell(int c, Widget w) => Expanded(
          flex: columns[c].flex,
          child: Align(
            alignment: columns[c].end
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: w,
          ),
        );
        return Align(
          alignment: Alignment.topCenter,
          child: Container(
            decoration: boxed(
              context,
              BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: Palette.border),
                color: Palette.card,
                boxShadow: Elevation.card,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Mockup: quiet capital labels on the card, no band.
                Container(
                  height: 48,
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.l + Space.s,
                    Space.sm,
                    Space.l + Space.s,
                    0,
                  ),
                  child: line([
                    for (final c in visible)
                      wrapCell(
                        c,
                        Text(
                          columns[c].label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Palette.muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.1,
                              ),
                        ),
                      ),
                  ]),
                ),
                Flexible(
                  child: rowCount == 0 && empty != null
                      ? Padding(
                          padding: const EdgeInsets.all(Space.xl),
                          child: Center(child: empty),
                        )
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Space.s,
                            0,
                            Space.s,
                            Space.s,
                          ),
                          // The rows sit together in one soft inner box.
                          child: Material(
                            color: Palette.inner,
                            borderRadius: BorderRadius.circular(Radii.inner),
                            clipBehavior: Clip.antiAlias,
                            child: ListView.separated(
                              shrinkWrap: true,
                              padding: const EdgeInsets.symmetric(
                                vertical: Space.xs,
                              ),
                              itemCount: rowCount,
                              separatorBuilder: (_, _) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Space.l,
                                ),
                                child: Divider(
                                  height: 1,
                                  color: Palette.border,
                                ),
                              ),
                              itemBuilder: (context, i) => InkWell(
                                onTap: onTapRow == null
                                    ? null
                                    : () => onTapRow(first + i),
                                hoverColor: Palette.text.withValues(alpha: .04),
                                splashColor: Palette.gold.withValues(
                                  alpha: .08,
                                ),
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 72,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Space.l,
                                    vertical: Space.s,
                                  ),
                                  child: line([
                                    for (final c in visible)
                                      wrapCell(c, cell(context, first + i, c)),
                                  ]),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
                if (pages > 1)
                  Pager(
                    page: page,
                    pages: pages,
                    from: first + 1,
                    to: first + rowCount,
                    total: widget.rowCount,
                    onPage: (p) => setState(() => _page = p),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "11–20 of 57", page numbers and arrows, under a table.
class Pager extends StatelessWidget {
  const Pager({
    super.key,
    required this.page,
    required this.pages,
    required this.from,
    required this.to,
    required this.total,
    required this.onPage,
  });
  final int page;
  final int pages;
  final int from;
  final int to;
  final int total;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final m = MaterialLocalizations.of(context);
    // At most five numbers, centred on the current page.
    final start = (page - 2).clamp(0, (pages - 5).clamp(0, pages));
    final numbers = [
      for (var i = start; i < (start + 5).clamp(0, pages); i++) i,
    ];

    Widget arrow(IconData icon, String tip, int? target) => IconButton(
      tooltip: tip,
      onPressed: target == null ? null : () => onPage(target),
      icon: Icon(icon, size: 18),
      color: Palette.gold,
      disabledColor: Palette.muted.withValues(alpha: .4),
    );
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.m,
        vertical: Space.s,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Palette.stroke)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              latinDigits(l.pageRange(from, to, total)),
              style: text.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          arrow(
            rtl ? PhosphorIconsBold.caretRight : PhosphorIconsBold.caretLeft,
            m.previousPageTooltip,
            page > 0 ? page - 1 : null,
          ),
          for (final i in numbers)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Pressable(
                radius: 99,
                onTap: i == page ? null : () => onPage(i),
                semanticLabel: '${i + 1}',
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == page ? Palette.gold : Colors.transparent,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: text.labelLarge?.copyWith(
                      color: i == page ? Palette.night : Palette.text,
                    ),
                  ),
                ),
              ),
            ),
          arrow(
            rtl ? PhosphorIconsBold.caretLeft : PhosphorIconsBold.caretRight,
            m.nextPageTooltip,
            page < pages - 1 ? page + 1 : null,
          ),
        ],
      ),
    );
  }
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
  });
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
    final rest = items.length - n;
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
            padding: const EdgeInsets.symmetric(vertical: Space.s),
            child: Center(
              child: PillButton(
                label: l.showMore(
                  rest < widget.pageSize ? rest : widget.pageSize,
                ),
                kind: PillKind.outline,
                height: 44,
                icon: const Icon(PhosphorIconsBold.caretDown, size: 18),
                onPressed: () => setState(() => _shown += widget.pageSize),
              ),
            ),
          ),
      ],
    );
  }
}

/// Standard dialog: icon badge, title, ornament, body, actions.
class FormDialog extends StatelessWidget {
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
    final text = Theme.of(context).textTheme;
    final phone = isPhoneWidth(context);
    return SheetFrame(
      maxWidth: maxWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(-.9, -1.4),
                      radius: 1.6,
                      colors: [
                        Palette.accent.withValues(alpha: 0.2),
                        Palette.accent.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  phone ? 20 : Space.l,
                  phone ? 26 : Space.l,
                  Space.s,
                  phone ? 12 : Space.m,
                ),
                child: Row(
                  children: [
                    IconBadge(icon, size: phone ? 40 : 48),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Text(
                        title,
                        style: phone
                            ? text.titleLarge?.copyWith(fontSize: 21)
                            : text.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      icon: Icon(PhosphorIconsBold.x, color: Palette.muted),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Divider(height: 1, color: Palette.stroke),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(phone ? 20 : Space.l),
              child: child,
            ),
          ),
          if (actions.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: phone ? 20 : Space.l,
                vertical: Space.m,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.1),
                border: Border(top: BorderSide(color: Palette.stroke)),
              ),
              // Phones: the buttons share the width and stay in reach of
              // the thumb, always visible under the scrolling form.
              child: phone
                  ? Row(
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: Space.s),
                          Expanded(
                            flex: i == actions.length - 1 ? 3 : 2,
                            child: actions[i],
                          ),
                        ],
                      ],
                    )
                  : Wrap(
                      alignment: WrapAlignment.end,
                      spacing: Space.s,
                      runSpacing: Space.s,
                      children: actions,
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
  bool _top = false;
  bool _bottom = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_edges);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealSelected();
      _edges();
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

  void _edges() {
    if (!mounted || !_scroll.hasClients) return;
    final p = _scroll.position;
    _savedOffset = p.pixels;
    final top = p.pixels > 1;
    final bottom = p.pixels < p.maxScrollExtent - 1;
    if (top != _top || bottom != _bottom) {
      setState(() {
        _top = top;
        _bottom = bottom;
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Content scrolling under an edge shows a hairline there, like iOS
    // bars, instead of fading the words (they stay fully readable).
    Widget edge(bool on) => AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: on ? 1 : 0,
      child: Container(height: 1, color: Palette.border),
    );
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _edges());
        return false;
      },
      child: _EdgeLines(
        top: edge(_top),
        bottom: edge(_bottom),
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: RawScrollbar(
            controller: _scroll,
            // The rail is too narrow for a thumb beside its icons.
            thickness: widget.rail ? 0 : null,
            thumbColor: Palette.gold.withValues(alpha: .35),
            radius: const Radius.circular(2),
            child: ListView(
              controller: _scroll,
              padding: EdgeInsets.zero,
              children: [
                for (var i = 0; i < widget.dests.length; i++) ...[
                  if (i > 0 &&
                      widget.dests[i].group != widget.dests[i - 1].group)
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
                      key: i == widget.selected ? _selectedKey : null,
                      dest: widget.dests[i],
                      selected: i == widget.selected,
                    ),
                ],
              ],
            ),
          ),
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
    padding: const EdgeInsetsDirectional.fromSTEB(14, 16, 14, 8),
    child: Text(
      navGroupName(AppLocalizations.of(context), group).toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w600,
        color: Palette.placeholder,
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
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 14, top: 2),
        child: Pressable(
          radius: 999,
          semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
          onTap: navHistory.back,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Palette.card,
              border: Border.all(color: Palette.stroke),
              boxShadow: Elevation.card,
            ),
            child: Icon(
              rtl ? PhosphorIconsBold.arrowRight : PhosphorIconsBold.arrowLeft,
              size: 20,
              color: Palette.gold,
            ),
          ),
        ),
      );
    },
  );
}

/// Which build is running ("Version 1a2b3c4"), so a report can always be
/// matched to the code. Set by CI with --dart-define=BUILD=<commit>.
class BuildTag extends StatelessWidget {
  const BuildTag({super.key});

  static const id = String.fromEnvironment('BUILD', defaultValue: 'dev');

  static var _taps = 0;
  static var _lastTap = DateTime(0);

  /// Five quick taps show or hide the smoothness meter.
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
    onTap: _tap,
    child: Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Text(
        'Version $id',
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: TextStyle(fontSize: 11, color: Palette.muted, letterSpacing: .4),
      ),
    ),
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
  '/admin/organs' || '/admin/visitor-categories' => BoxTone.waiting,
  _ => BoxTone.past,
};

/// One page in the phone menu: a tinted tile with its icon and name.
Widget _menuGrid(List<NavDest> dests, List<NavDest> all, String here) =>
    LayoutBuilder(
      builder: (context, box) {
        final gap = lookBoxed ? Space.s : 12.0;
        // Three per row on phones (an app-home grid), so the whole menu
        // fits on about one screen; two when very narrow or large text.
        final cols =
            box.maxWidth >= 300 &&
                MediaQuery.textScalerOf(context).scale(1) <= 1.3
            ? 3
            : 2;
        final w = ((box.maxWidth - gap * (cols - 1)) / cols).floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final d in dests)
              SizedBox(
                width: w,
                child: _MenuTile(
                  dest: d,
                  selected: d.path == here,
                  tone: toneOfPage(d.path),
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
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.fromLTRB(
          Space.xs,
          Space.sm,
          Space.xs,
          Space.sm,
        ),
        decoration: cardDecoration(
          context,
          borderColor: selected ? tone.fill : null,
          borderWidth: selected ? 1.5 : 1,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ToneIcon(dest.selectedIcon, tone, size: 40),
                if (count != null && count.count > 0)
                  PositionedDirectional(
                    top: -6,
                    end: -10,
                    child: NavBadge(count: count, compact: true),
                  ),
              ],
            ),
            const SizedBox(height: Space.s),
            Text(
              dest.short ?? dest.label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: text.labelLarge?.copyWith(
                fontSize: 13,
                height: 1.2,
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
  const NavBadge({super.key, required this.count, this.compact = false});
  final NavCount count;

  /// Smaller, ringed, to sit on a tab icon.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    // Tab icons: a small red counter (mockups). Sidebar: a quiet grey
    // pill, red-tinted only when something is urgent.
    final fill = compact
        ? Palette.urgent
        : (count.urgent ? Palette.urgentSoft : Palette.innerHigh);
    final ink = compact
        ? Palette.onInk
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
        constraints: BoxConstraints(minWidth: compact ? 18 : 24),
        height: compact ? 18 : 22,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(11),
          border: compact ? Border.all(color: Palette.card, width: 2) : null,
        ),
        child: Text(
          count.count > 99 ? '99+' : '${count.count}',
          style: TextStyle(
            fontSize: 11,
            height: 1,
            fontWeight: FontWeight.w700,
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

/// A scroll area with a line at each edge that content runs under.
class _EdgeLines extends StatelessWidget {
  const _EdgeLines({
    required this.top,
    required this.bottom,
    required this.child,
  });
  final Widget top;
  final Widget bottom;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: ClipRect(child: child)),
      Positioned(top: 0, left: 0, right: 0, child: top),
      Positioned(bottom: 0, left: 0, right: 0, child: bottom),
    ],
  );
}
