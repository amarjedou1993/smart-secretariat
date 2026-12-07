import 'dart:async';

import 'package:smart_secretariat/app/brief.dart';
import 'package:smart_secretariat/app/providers.dart';

/// The tests read French labels; the app itself starts in Arabic.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LocaleController.fallback = 'fr';
  // The morning brief opens by itself only in test/brief_test.dart.
  BriefSchedule.enabled = false;
  await testMain();
}
