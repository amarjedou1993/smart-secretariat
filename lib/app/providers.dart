import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/fake/fake_reception.dart';
import '../data/fake/fake_repositories.dart';
import '../data/fake/fake_staff.dart';
import '../data/firebase/firebase_reception.dart';
import '../data/firebase/firebase_repositories.dart';
import '../data/firebase/firebase_staff.dart';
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

final summonRepositoryProvider = Provider<SummonRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseSummonRepository()
      : FakeSummonRepository(clock: ref.read(clockProvider)),
);

final callRepositoryProvider = Provider<CallRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseCallRepository()
      : FakeCallRepository(),
);

final presenceRepositoryProvider = Provider<PresenceRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebasePresenceRepository()
      : FakePresenceRepository(
          initial: const {'p-as': Presence.office, 'p-ma': Presence.meeting},
        ),
);

final photoRequestRepositoryProvider = Provider<PhotoRequestRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebasePhotoRequestRepository()
      : FakePhotoRequestRepository(ref.watch(directoryRepositoryProvider)),
);

final audienceRepositoryProvider = Provider<AudienceRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseAudienceRepository()
      : FakeAudienceRepository(
          ref.watch(agendaRepositoryProvider),
          clock: ref.read(clockProvider),
        ),
);

final instructionRepositoryProvider = Provider<InstructionRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseInstructionRepository()
      : FakeInstructionRepository(clock: ref.read(clockProvider)),
);

final folderRepositoryProvider = Provider<FolderRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseFolderRepository()
      : FakeFolderRepository(clock: ref.read(clockProvider)),
);

final meetingRepositoryProvider = Provider<MeetingRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseMeetingRepository()
      : FakeMeetingRepository(clock: ref.read(clockProvider)),
);

final currentUserProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).watchUser(),
);

final deviceProfileProvider = FutureProvider<DeviceProfile?>(
  (ref) => ref.watch(authRepositoryProvider).deviceProfile(),
);

/// The interface language: Arabic by default, French on demand.
/// The choice is kept on the device and restored at the next start.
class LocaleController extends Notifier<Locale> {
  static const _key = 'ui_locale';

  /// Language before any choice. Tests set it to French.
  static String fallback = 'ar';
  static const _define = String.fromEnvironment('LOCALE');

  @override
  Locale build() {
    if (_define.isEmpty) _restore();
    return Locale(_define.isEmpty ? fallback : _define);
  }

  Future<void> _restore() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      if (saved != null && saved != state.languageCode) state = Locale(saved);
    } on Object {
      // No storage (tests): keep the fallback.
    }
  }

  void set(Locale locale) {
    state = locale;
    SharedPreferences.getInstance()
        .then((p) => p.setString(_key, locale.languageCode))
        .ignore();
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

/// The clock used by time-dependent widgets (daylight, sun arc). Tests and
/// demo rehearsals override it to freeze the time.
/// Review builds only: `--dart-define=DEMO_CLOCK=10:42` runs the app as if
/// it were that time today (screenshots of a morning while it is evening).
const _demoClock = String.fromEnvironment('DEMO_CLOCK');

final clockProvider = Provider<DateTime Function()>((ref) {
  final hm = _demoClock.split(':');
  if (hm.length != 2) return DateTime.now;
  final start = DateTime.now();
  final base = DateTime(
    start.year,
    start.month,
    start.day,
    int.tryParse(hm[0]) ?? 10,
    int.tryParse(hm[1]) ?? 0,
  );
  return () => base.add(DateTime.now().difference(start));
});

/// Current time, ticking every second (header clocks, greetings).
final nowProvider = StreamProvider<DateTime>((ref) async* {
  final clock = ref.watch(clockProvider);
  yield clock();
  yield* Stream<DateTime>.periodic(const Duration(seconds: 1), (_) => clock());
});

final auditRepositoryProvider = Provider<AuditRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseAuditRepository()
      : FakeAuditRepository(clock: ref.read(clockProvider)),
);

final deviceRepositoryProvider = Provider<DeviceRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseDeviceRepository()
      : FakeDeviceRepository(clock: ref.read(clockProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseSettingsRepository()
      : FakeSettingsRepository(),
);

final organRepositoryProvider = Provider<OrganRepository>(
  (ref) => ref.watch(backendProvider) == Backend.firebase
      ? FirebaseOrganRepository()
      : FakeOrganRepository(),
);
