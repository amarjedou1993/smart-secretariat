import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/calls.dart' show lineOf;
import 'app/app.dart';
import 'app/office_board.dart' show OfficeBoardPref;
import 'app/providers.dart';
import 'app/reception.dart';
import 'app/server_address.dart';
import 'core/photo.dart' show serverPhoto;
import 'core/refusal.dart';
import 'core/server_photo.dart';
import 'core/theme/app_icons.dart';
import 'core/widgets/app_shell.dart' show PrincipalNavPref, SidebarPref;
import 'features/agenda/agenda_screen.dart' show AgendaPref;
import 'data/models.dart';
import 'data/fake/fake_repositories.dart';
import 'data/repositories.dart' show ServerFailure;
import 'features/reception/reception_ui.dart' show toast;
import 'l10n/app_localizations.dart';
import 'firebase_options.dart';

/// `--dart-define=BACKEND=fake` forces the in-memory demo data.
const _backendDefine = String.fromEnvironment('BACKEND');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await WallStart.load();
  await SidebarPref.load();
  await PrincipalNavPref.load();
  await AgendaPref.load();
  await OfficeBoardPref.load();
  _sayRefusals();
  await _start();
}

/// An action the server refused, or could not receive, ends here when no
/// screen handles it: it must never look done.
void _sayRefusals() {
  final before = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, trace) {
    final messenger = appMessengerKey.currentState;
    if (error is! ServerFailure || messenger == null) {
      return before?.call(error, trace) ?? false;
    }
    toast(
      messenger.context,
      refusalText(AppLocalizations.of(messenger.context), error),
      icon: AppIcons.warningCircle,
    );
    return true;
  };
}

ProviderContainer? _running;

/// Opens the app on the server chosen on this device, on the online demo,
/// or on the in-memory data. Called again when another server is chosen.
Future<void> _start() async {
  var backend = Backend.fake;
  final server = _backendDefine == 'fake' ? null : await ServerAddress.saved();
  final options = DefaultFirebaseOptions.currentPlatform;
  if (server != null) {
    backend = Backend.server;
  } else if (_backendDefine != 'fake' && options != null) {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);
    backend = Backend.firebase;
  }
  // Design review builds only: `--dart-define=BACKEND=fake --dart-define=AUTOLOGIN=admin@demo.mr`.
  const autologin = String.fromEnvironment('AUTOLOGIN');
  final overrides = [
    backendProvider.overrideWithValue(backend),
    if (server != null) serverAddressProvider.overrideWithValue(server),
    if (!kIsWeb && backend != Backend.fake)
      restartProvider.overrideWithValue(_start),
  ];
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
  if (server != null) {
    final api = container.read(serverApiProvider);
    serverPhoto = (path) => ServerPhoto(api, path);
  } else {
    serverPhoto = null;
  }
  final before = _running;
  _running = container;
  runApp(
    UncontrolledProviderScope(
      key: ObjectKey(container),
      container: container,
      child: const SmartSecretariatApp(),
    ),
  );
  if (before != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) => before.dispose());
  }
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
