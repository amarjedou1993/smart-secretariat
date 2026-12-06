import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

/// The screens the person opened, in order, so the back arrow (and the
/// Android back button) returns to the previous one rather than home.
class NavHistory extends ChangeNotifier {
  final _stack = <String>[];
  bool _goingBack = false;
  GoRouter? _router;

  bool get canGoBack => _stack.length > 1;

  void attach(GoRouter router) {
    _router = router;
    router.routerDelegate.addListener(_onChange);
  }

  void _onChange() {
    final loc = _router?.routerDelegate.currentConfiguration.uri.toString();
    if (loc == null) return;
    if (loc.startsWith('/login') || loc.startsWith('/splash')) {
      // Signed out (or restoring): a fresh start.
      if (_stack.isNotEmpty) {
        _stack.clear();
        notifyListeners();
      }
      return;
    }
    if (_goingBack) {
      _goingBack = false;
    } else if (_stack.isEmpty || _stack.last != loc) {
      _stack.add(loc);
      // Home is the root: coming back to it starts a new trail.
      if (loc == '/') {
        _stack
          ..clear()
          ..add(loc);
      }
      if (_stack.length > 30) _stack.removeAt(0);
    }
    notifyListeners();
  }

  /// Goes to the previous screen. Returns false when there is none.
  bool back() {
    final router = _router;
    if (router == null || !canGoBack) return false;
    _stack.removeLast();
    _goingBack = true;
    router.go(_stack.last);
    return true;
  }
}

final navHistory = NavHistory();
