import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'app/reception.dart';
import 'data/fake/fake_repositories.dart';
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
  // Design review builds only: `--dart-define=BACKEND=fake --dart-define=AUTOLOGIN=admin@demo.mr`.
  const autologin = String.fromEnvironment('AUTOLOGIN');
  final overrides = [backendProvider.overrideWithValue(backend)];
  if (backend == Backend.fake && autologin.isNotEmpty) {
    final auth = FakeAuthRepository();
    if (autologin == 'minister') {
      await auth.signInWithPin(auth.profile!, '1234');
    } else {
      await auth.signInWithEmail(autologin, 'demo1234');
    }
    overrides.add(authRepositoryProvider.overrideWithValue(auth));
  }
  final container = ProviderContainer(overrides: overrides);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const SmartSecretariatApp(),
    ),
  );
  // Design review only: `--dart-define=DEMO_ARRIVAL=diplomat` registers a
  // visitor of that category a few seconds after start.
  const arrival = String.fromEnvironment('DEMO_ARRIVAL');
  if (backend == Backend.fake && arrival.isNotEmpty) {
    Future<void>.delayed(const Duration(seconds: 4), () {
      container
          .read(receptionProvider)
          .registerVisit(
            visitorName: "S.E. l'Ambassadeur d'Italie",
            organisation: "Ambassade d'Italie",
            purpose: 'Exposition des manuscrits de Chinguetti à Rome',
            categoryId: arrival,
          );
    });
  }
}
