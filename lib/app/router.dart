import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models.dart';
import '../data/repositories.dart';
import '../features/admin/accounts_screen.dart';
import '../features/admin/directory_admin_screen.dart';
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
      if (state.matchedLocation == '/admin/accounts' && role != Role.superAdmin)
        return '/';
      if (state.matchedLocation.startsWith('/admin') &&
          !(role?.canManageDirectory ?? false))
        return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/', builder: (_, _) => const WelcomeScreen()),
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
