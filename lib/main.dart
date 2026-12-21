import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/calls.dart' show lineOf;
import 'app/app.dart';
import 'app/providers.dart';
import 'app/reception.dart';
import 'core/widgets/app_shell.dart' show PrincipalNavPref, SidebarPref;
import 'features/agenda/agenda_screen.dart' show AgendaPref;
import 'data/models.dart';
import 'data/fake/fake_repositories.dart';
import 'firebase_options.dart';

/// `--dart-define=BACKEND=fake` forces the in-memory demo data.
const _backendDefine = String.fromEnvironment('BACKEND');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await WallStart.load();
  await SidebarPref.load();
  await PrincipalNavPref.load();
  await AgendaPref.load();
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
    // `--dart-define=RESTORE_MS=900`: the session comes back late, as after
    // a reload with Firebase, to check that no login page flashes.
    const restoreMs = int.fromEnvironment('RESTORE_MS');
    if (restoreMs > 0) {
      auth.restoreLater(const Duration(milliseconds: restoreMs));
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
  // `--dart-define=DEMO_SUMMON=true` summons the signed-in person.
  const summon = bool.fromEnvironment('DEMO_SUMMON');
  if (backend == Backend.fake && summon) {
    Future<void>.delayed(const Duration(seconds: 4), () {
      final me = container.read(authRepositoryProvider).currentUser;
      if (me == null) return;
      container
          .read(summonRepositoryProvider)
          .send(
            Summon(
              id: '',
              toPersonId: me.personId,
              toName: me.displayName,
              fromName: 'Monsieur le Ministre',
              urgency: SummonUrgency.urgent,
              note: 'Dossier du festival, avec le budget',
              createdAt: DateTime.now(),
            ),
          );
    });
  }
  // `--dart-define=DEMO_CALL=true`: the first waiting visitor is admitted
  // after a few seconds (the wall screen calls their number).
  const call = bool.fromEnvironment('DEMO_CALL');
  if (backend == Backend.fake && call) {
    container.listen(todayVisitsProvider, (_, _) {});
    Future<void>.delayed(const Duration(seconds: 6), () {
      final waiting = container.read(waitingVisitsProvider);
      if (waiting.isNotEmpty) {
        container.read(receptionProvider).admit(waiting.first);
      }
    });
  }
  // `--dart-define=DEMO_RING=true`: the minister calls the signed-in
  // account a few seconds after start (the incoming call screen).
  const ring = bool.fromEnvironment('DEMO_RING');
  if (backend == Backend.fake && ring) {
    Future<void>.delayed(const Duration(seconds: 5), () {
      final me = container.read(authRepositoryProvider).currentUser;
      if (me == null) return;
      container
          .read(callRepositoryProvider)
          .start(
            VoiceCall(
              id: '',
              fromUid: 'u-min',
              fromLine: 'minister',
              fromName: 'Monsieur le Ministre',
              toLine: lineOf(me),
              toName: me.displayName,
              createdAt: DateTime.now(),
              offer: const {'type': 'offer', 'sdp': 'demo'},
            ),
          );
    });
  }
  if (backend == Backend.fake && arrival.isNotEmpty) {
    Future<void>.delayed(const Duration(seconds: 4), () {
      container
          .read(receptionProvider)
          .registerVisit(
            visitorName: "S.E. l'Ambassadeur d'Italie",
            organisation: "Ambassade d'Italie",
            purpose: 'Exposition des manuscrits de Chinguetti à Rome',
            categoryId: arrival,
            delegation: const [
              DelegationMember(
                name: 'Giulia Bianchi',
                title: 'Conseillère culturelle',
              ),
              DelegationMember(
                name: 'Marco Rossi',
                title: 'Premier secrétaire',
              ),
            ],
          );
    });
  }
}
