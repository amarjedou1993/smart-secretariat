import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'firebase_options.dart';

/// `--dart-define=BACKEND=fake` forces the in-memory demo data.
const _backendDefine = String.fromEnvironment('BACKEND');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var backend = Backend.fake;
  final options = DefaultFirebaseOptions.currentPlatform;
  if (_backendDefine != 'fake' && options != null) {
    await Firebase.initializeApp(options: options);
    backend = Backend.firebase;
  }
  runApp(ProviderScope(
    overrides: [backendProvider.overrideWithValue(backend)],
    child: const SmartSecretariatApp(),
  ));
}
