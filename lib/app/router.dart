import '../features/calls/calls_screen.dart';
import 'calls.dart' show canPlaceCalls;
import '../features/notifications/notification_center.dart'
    show NotificationsScreen;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:material_ui/material_ui.dart';

import '../core/nav_history.dart';
import '../core/theme/tokens.dart';
import '../core/widgets/app_shell.dart' show NavFrame;
import '../core/widgets/ui.dart' show AppMonogram;
import '../data/models.dart';
import '../data/repositories.dart';
import '../features/admin/accounts_screen.dart';
import '../features/admin/directory_admin_screen.dart';
import '../features/admin/visitor_categories_screen.dart';
import '../features/agenda/agenda_screen.dart';
import '../features/brief/brief_screen.dart';
import '../features/folders/folders_screen.dart';
import '../features/search/command_palette.dart';
import '../features/reception/visitors_screen.dart';
import 'reception.dart' show WallStart;
import '../features/speeches/speeches_screen.dart';
import '../features/summons/summons_screen.dart';
import '../features/staff/audiences_screen.dart';
import '../features/staff/instructions_screen.dart';
import '../features/meetings/meetings_screen.dart';
import '../features/admin/audit_screen.dart';
import '../features/admin/devices_screen.dart';
import '../features/admin/settings_screen.dart';
import '../features/protocol/protocol_ui.dart';
import '../features/organs/organs_ui.dart';
import '../features/auth/login_screen.dart';
import '../features/directory/directory_screen.dart';
import '../features/home/welcome_screen.dart';
import '../features/home/principal_home.dart' show DecideScreen;
import '../features/performance/performance_screen.dart';
import '../features/wall/wall_screen.dart';
import '../features/staff/my_space_screen.dart';
import 'admin.dart' show settingsProvider;
import 'providers.dart';
import 'speeches.dart';

/// Re-runs the router's redirect whenever the signed-in user changes.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(AuthRepository auth) {
    _sub = auth.watchUser().listen((_) {
      resolved = true;
      notifyListeners();
    });
  }

  /// False until the saved session has been restored (or found absent):
  /// until then nobody is sent to the login page.
  bool resolved = false;

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final refresh = _AuthListenable(auth);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final atLogin = loc == '/login';
      final atSplash = loc == '/splash';
      final from = state.uri.queryParameters['from'];
      String keep(String target) {
        final here = (atLogin || atSplash) ? from : state.uri.toString();
        if (here == null || here == '/' || here.startsWith('/login')) {
          return target;
        }
        return '$target?from=${Uri.encodeComponent(here)}';
      }

      // A refresh: wait for the saved session instead of flashing login.
      if (!refresh.resolved) return atSplash ? null : keep('/splash');
      final signedIn = auth.currentUser != null;
      if (!signedIn) return atLogin ? null : keep('/login');
      if (atLogin || atSplash) {
        final back = from;
        return back != null &&
                back.startsWith('/') &&
                !back.startsWith('/login') &&
                !back.startsWith('/splash')
            ? back
            : auth.currentUser?.role == Role.wallScreen
            ? '/wall'
            : WallStart.enabled &&
                  ((auth.currentUser?.role.canReceiveVisitors ?? false))
            ? '/wall'
            : '/';
      }
      final role = auth.currentUser?.role;
      final path = state.matchedLocation;
      // The front desk's first page is the waiting room, as on the web.
      if (role == Role.reception && path == '/') return '/visitors';
      // The lobby's TV account: the wall and nothing else.
      if (role == Role.wallScreen) return path == '/wall' ? null : '/wall';
      if ((path == '/admin/accounts' ||
              path == '/admin/visitor-categories' ||
              path == '/admin/audit' ||
              path == '/admin/devices' ||
              path == '/admin/settings' ||
              path == '/admin/protocol') &&
          role != Role.superAdmin) {
        return '/';
      }
      if (path == '/wall' &&
          !((role?.canReceiveVisitors ?? false) || role == Role.superAdmin)) {
        return '/';
      }
      if ((path == '/agenda' || path == '/protocol') &&
          !(role?.seesAgenda ?? false)) {
        return '/';
      }
      // Staff have these two by permission. Until the permissions are read
      // the page opens, and shows only what they allow.
      if ((path == '/speeches' || path == '/programme') &&
          (role?.onlyMySpace ?? false) &&
          ref.read(myGrantsProvider).hasValue &&
          !ref.read(entrustedPagesProvider).contains(path)) {
        return '/';
      }
      if (path == '/speeches' &&
          !((role?.canManageAgenda ?? false) || (role?.onlyMySpace ?? false))) {
        return '/';
      }
      if (path == '/programme' && !(role?.onlyMySpace ?? false)) {
        return (role?.seesAgenda ?? false) ? '/agenda' : '/';
      }
      if (path == '/visitors' && !(role?.seesVisitors ?? false)) return '/';
      if (path == '/summons' && !(role?.canSummon ?? false)) return '/';
      if (path == '/calls' && !(role != null && canPlaceCalls(role))) {
        return '/';
      }
      if ((path == '/audiences' ||
              path == '/brief' ||
              path == '/folders' ||
              path == '/instructions' ||
              path == '/performance' ||
              path == '/meetings') &&
          !(role?.handlesAudiences ?? false)) {
        return '/';
      }
      if (path == '/directory' && !(role?.seesDirectory ?? false)) return '/';
      // A switched-off module has no page.
      final module = AppModule.ofPath(path);
      if (module != null && !ref.read(settingsProvider).has(module)) {
        return '/';
      }
      if (path == '/me' && role != Role.secretaryGeneral) return '/';
      if (state.matchedLocation.startsWith('/admin') &&
          !(role?.canManageDirectory ?? false)) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (_, state) => _page(state, LoginScreen()),
      ),
      // The lobby's TV: full screen, outside the frame with the sidebar.
      GoRoute(
        path: '/wall',
        pageBuilder: (_, state) => _page(state, WallScreen()),
      ),
      GoRoute(
        path: '/splash',
        pageBuilder: (_, state) => _page(state, _Splash()),
      ),
      ShellRoute(
        builder: (context, state, child) => CommandPaletteHost(
          child: NavFrame(
            location: state.matchedLocation,
            child: BriefAutoOpen(child: child),
          ),
        ),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (_, state) => _page(state, WelcomeScreen()),
          ),
          GoRoute(
            path: '/me',
            pageBuilder: (_, state) => _page(state, MySpaceScreen()),
          ),
          GoRoute(
            path: '/decide',
            pageBuilder: (_, state) => _page(state, DecideScreen()),
          ),
          GoRoute(
            path: '/brief',
            pageBuilder: (_, state) => _page(state, BriefScreen()),
          ),
          GoRoute(
            path: '/folders',
            pageBuilder: (_, state) => _page(state, const FoldersScreen()),
          ),
          GoRoute(
            path: '/agenda',
            pageBuilder: (_, state) => _page(state, const AgendaScreen()),
          ),
          GoRoute(
            path: '/speeches',
            pageBuilder: (_, state) => _page(state, const SpeechesScreen()),
          ),
          GoRoute(
            path: '/programme',
            pageBuilder: (_, state) => _page(state, const ProgrammeScreen()),
          ),
          GoRoute(
            path: '/visitors',
            pageBuilder: (_, state) => _page(state, const VisitorsScreen()),
          ),
          GoRoute(
            path: '/calls',
            pageBuilder: (_, state) => _page(state, const CallsScreen()),
          ),
          GoRoute(
            path: '/summons',
            pageBuilder: (_, state) => _page(state, const SummonsScreen()),
          ),
          GoRoute(
            path: '/audiences',
            pageBuilder: (_, state) => _page(state, const AudiencesScreen()),
          ),
          GoRoute(
            path: '/performance',
            pageBuilder: (_, state) => _page(state, const PerformanceScreen()),
          ),
          GoRoute(
            path: '/meetings',
            pageBuilder: (_, state) => _page(state, const MeetingsScreen()),
          ),
          GoRoute(
            path: '/instructions',
            pageBuilder: (_, state) => _page(state, const InstructionsScreen()),
          ),
          GoRoute(
            path: '/admin/visitor-categories',
            pageBuilder: (_, state) =>
                _page(state, const VisitorCategoriesScreen()),
          ),
          GoRoute(
            path: '/directory',
            pageBuilder: (_, state) => _page(state, const DirectoryScreen()),
          ),
          GoRoute(
            path: '/admin/directory',
            pageBuilder: (_, state) =>
                _page(state, const DirectoryAdminScreen()),
          ),
          GoRoute(
            path: '/notifications',
            pageBuilder: (_, state) =>
                _page(state, const NotificationsScreen()),
          ),
          GoRoute(
            path: '/organs',
            pageBuilder: (_, state) =>
                _page(state, const OrgansAdminScreen(readOnly: true)),
          ),
          GoRoute(
            path: '/admin/organs',
            pageBuilder: (_, state) => _page(state, const OrgansAdminScreen()),
          ),
          GoRoute(
            path: '/admin/audit',
            pageBuilder: (_, state) => _page(state, const AuditScreen()),
          ),
          GoRoute(
            path: '/admin/devices',
            pageBuilder: (_, state) => _page(state, const DevicesScreen()),
          ),
          GoRoute(
            path: '/protocol',
            pageBuilder: (_, state) =>
                _page(state, const ProtocolCalendarScreen(readOnly: true)),
          ),
          GoRoute(
            path: '/admin/protocol',
            pageBuilder: (_, state) =>
                _page(state, const ProtocolCalendarScreen()),
          ),
          GoRoute(
            path: '/admin/settings',
            pageBuilder: (_, state) => _page(state, const SettingsScreen()),
          ),
          GoRoute(
            path: '/admin/accounts',
            pageBuilder: (_, state) => _page(state, const AccountsScreen()),
          ),
        ],
      ),
    ],
  );
  navHistory.attach(router);
  return router;
});

/// Shown for the instant it takes to restore the session after a refresh:
/// the crest on the night background, the same as the native splash.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Palette.page,
    child: Center(child: AppMonogram(size: 72)),
  );
}

/// Screen change: the new screen fades in while rising a few pixels, the
/// way Airbnb moves between tabs. Quick (260 ms) so it never feels slow.
CustomTransitionPage<void> _page(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      transitionsBuilder: (context, animation, secondary, child) {
        // Reduced motion: a plain cross-fade, no travel.
        if (MediaQuery.disableAnimationsOf(context)) {
          return FadeTransition(opacity: animation, child: child);
        }
        final t = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        // The page being left fades out under the new one, so the two
        // never show through each other over the shared frame.
        return FadeTransition(
          opacity: ReverseAnimation(
            CurvedAnimation(parent: secondary, curve: Curves.easeOutCubic),
          ),
          child: FadeTransition(
            opacity: t,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .015),
                end: Offset.zero,
              ).animate(t),
              child: child,
            ),
          ),
        );
      },
    );
