import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models.dart';
import '../data/repositories.dart';
import '../features/admin/accounts_screen.dart';
import '../features/admin/directory_admin_screen.dart';
import '../features/admin/visitor_categories_screen.dart';
import '../features/agenda/agenda_screen.dart';
import '../features/reception/visitors_screen.dart';
import '../features/summons/summons_screen.dart';
import '../features/staff/audiences_screen.dart';
import '../features/staff/instructions_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/directory/directory_screen.dart';
import '../features/home/welcome_screen.dart';
import 'providers.dart';

/// Re-runs the router's redirect whenever the signed-in user changes.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(AuthRepository auth) {
    _sub = auth.watchUser().listen((_) => notifyListeners());
  }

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

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final signedIn = auth.currentUser != null;
      final atLogin = state.matchedLocation == '/login';
      if (!signedIn && !atLogin) return '/login';
      if (signedIn && atLogin) return '/';
      final role = auth.currentUser?.role;
      final path = state.matchedLocation;
      if ((path == '/admin/accounts' || path == '/admin/visitor-categories') &&
          role != Role.superAdmin) {
        return '/';
      }
      if (path == '/agenda' && !(role?.seesAgenda ?? false)) return '/';
      if (path == '/visitors' && !(role?.seesVisitors ?? false)) return '/';
      if (path == '/summons' && !(role?.canSummon ?? false)) return '/';
      if ((path == '/audiences' || path == '/instructions') &&
          !(role?.handlesAudiences ?? false)) {
        return '/';
      }
      if (path == '/directory' && !(role?.seesDirectory ?? false)) return '/';
      if (state.matchedLocation.startsWith('/admin') &&
          !(role?.canManageDirectory ?? false))
        return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/agenda', builder: (_, _) => const AgendaScreen()),
      GoRoute(path: '/visitors', builder: (_, _) => const VisitorsScreen()),
      GoRoute(path: '/summons', builder: (_, _) => const SummonsScreen()),
      GoRoute(path: '/audiences', builder: (_, _) => const AudiencesScreen()),
      GoRoute(
        path: '/instructions',
        builder: (_, _) => const InstructionsScreen(),
      ),
      GoRoute(
        path: '/admin/visitor-categories',
        builder: (_, _) => const VisitorCategoriesScreen(),
      ),
      GoRoute(path: '/directory', builder: (_, _) => const DirectoryScreen()),
      GoRoute(
        path: '/admin/directory',
        builder: (_, _) => const DirectoryAdminScreen(),
      ),
      GoRoute(
        path: '/admin/accounts',
        builder: (_, _) => const AccountsScreen(),
      ),
    ],
  );
});
