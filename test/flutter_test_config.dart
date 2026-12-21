import 'dart:async';

import 'package:smart_secretariat/app/brief.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/theme_mode.dart';
import 'package:smart_secretariat/data/fake/demo_history.dart';

/// The tests read French labels; the app itself starts in Arabic.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LocaleController.fallback = 'fr';
  LookModeController.fallback = LookMode.light;
  // The morning brief opens by itself only in test/brief_test.dart.
  BriefSchedule.enabled = false;
  // Two months of demo history only where a test asks for it.
  DemoHistory.enabled = false;
  await testMain();
}
