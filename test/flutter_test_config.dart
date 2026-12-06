import 'dart:async';

import 'package:smart_secretariat/app/providers.dart';

/// The tests read French labels; the app itself starts in Arabic.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LocaleController.fallback = 'fr';
  await testMain();
}
