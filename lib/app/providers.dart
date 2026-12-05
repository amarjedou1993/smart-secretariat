import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fake/fake_reception.dart';
import '../data/fake/fake_repositories.dart';
import '../data/firebase/firebase_reception.dart';
import '../data/firebase/firebase_repositories.dart';
import '../data/models.dart';
import '../data/repositories.dart';

/// Which surface this build runs as. The web build is the administration
/// dashboard; Android builds are the tablet / phone app. Override with
/// `--dart-define=SURFACE=dashboard` or `SURFACE=device` while developing.
enum Surface { device, dashboard }

const _surfaceDefine = String.fromEnvironment('SURFACE');

final surfaceProvider = Provider<Surface>((ref) {
  if (_surfaceDefine == 'dashboard') return Surface.dashboard;
  if (_surfaceDefine == 'device') return Surface.device;
  return kIsWeb ? Surface.dashboard : Surface.device;
});

/// Data layer. Phase 0 wires the in-memory implementations; the Firebase
/// implementations replace them here once the demo project exists, and the
/// on-premise ones in phase 6. Screens never change.
enum Backend { fake, firebase }

/// Set in main() once Firebase is initialised; tests keep the default.
final backendProvider = Provider<Backend>((ref) => Backend.fake);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseAuthRepository()
      : FakeAuthRepository(),
);
final directoryRepositoryProvider = Provider<DirectoryRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseDirectoryRepository()
      : FakeDirectoryRepository(),
);
final visitorCategoryRepositoryProvider = Provider<VisitorCategoryRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseVisitorCategoryRepository()
      : FakeVisitorCategoryRepository(),
);

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseAccountRepository()
      : FakeAccountRepository(),
);

final agendaRepositoryProvider = Provider<AgendaRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseAgendaRepository()
      : FakeAgendaRepository(clock: ref.read(clockProvider)),
);

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseVisitRepository()
      : FakeVisitRepository(clock: ref.read(clockProvider)),
);

final noticeRepositoryProvider = Provider<NoticeRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseNoticeRepository()
      : FakeNoticeRepository(),
);

final currentUserProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).watchUser(),
);

final deviceProfileProvider = FutureProvider<DeviceProfile?>(
  (ref) => ref.watch(authRepositoryProvider).deviceProfile(),
);

/// The interface language: French by default, Arabic on demand.
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() =>
      const Locale(String.fromEnvironment('LOCALE', defaultValue: 'fr'));

  void set(Locale locale) => state = locale;
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

/// The clock used by time-dependent widgets (daylight, sun arc). Tests and
/// demo rehearsals override it to freeze the time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Current time, ticking every second (header clocks, greetings).
final nowProvider = StreamProvider<DateTime>((ref) async* {
  final clock = ref.watch(clockProvider);
  yield clock();
  yield* Stream<DateTime>.periodic(const Duration(seconds: 1), (_) => clock());
});
