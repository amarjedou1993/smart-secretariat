import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/fake/fake_reception.dart';
import '../data/fake/fake_repositories.dart';
import '../data/fake/fake_speeches.dart';
import '../data/fake/fake_staff.dart';
import '../data/firebase/firebase_reception.dart';
import '../data/firebase/firebase_repositories.dart';
import '../data/firebase/firebase_speeches.dart';
import '../data/firebase/firebase_staff.dart';
import '../data/models.dart';
import '../data/repositories.dart';
import '../data/server/server_admin.dart';
import '../data/server/server_api.dart';
import '../data/server/server_auth.dart';
import '../data/server/server_reception.dart';
import '../data/server/server_speeches.dart';
import '../data/server/server_staff.dart';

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
enum Backend { fake, firebase, server }

/// Set in main() once Firebase is initialised; tests keep the default.
final backendProvider = Provider<Backend>((ref) => Backend.fake);

/// The ministry's server, when [Backend.server]: main() gives its address.
final serverAddressProvider = Provider<Uri>(
  (ref) => throw StateError('no server address'),
);

/// Starts the app again, on the server just chosen. Null where the server
/// cannot be chosen (web, tests).
final restartProvider = Provider<Future<void> Function()?>((ref) => null);

/// Where the session is kept on this device.
final vaultProvider = Provider<Vault>((ref) => DeviceVault());

final serverApiProvider = Provider<ServerApi>((ref) {
  final api = ServerApi(ref.watch(serverAddressProvider));
  ref.onDispose(api.dispose);
  return api;
});

final serverAuthProvider = Provider<ServerAuthRepository>((ref) {
  final auth = ServerAuthRepository(
    ref.watch(serverApiProvider),
    ref.watch(vaultProvider),
  );
  ref.onDispose(auth.dispose);
  return auth;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseAuthRepository(),
    Backend.server => ref.watch(serverAuthProvider),
    Backend.fake => FakeAuthRepository(),
  },
);
final directoryRepositoryProvider = Provider<DirectoryRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseDirectoryRepository(),
    Backend.server => ServerDirectoryRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeDirectoryRepository(),
  },
);
final visitorCategoryRepositoryProvider = Provider<VisitorCategoryRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseVisitorCategoryRepository(),
    Backend.server => ServerVisitorCategoryRepository(
      ref.watch(serverApiProvider),
    ),
    Backend.fake => FakeVisitorCategoryRepository(),
  },
);

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseAccountRepository(),
    Backend.server => ServerAccountRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeAccountRepository(),
  },
);

final agendaRepositoryProvider = Provider<AgendaRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseAgendaRepository(),
    Backend.server => ServerAgendaRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeAgendaRepository(clock: ref.read(clockProvider)),
  },
);

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseVisitRepository(),
    Backend.server => ServerVisitRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeVisitRepository(clock: ref.read(clockProvider)),
  },
);

final noticeRepositoryProvider = Provider<NoticeRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseNoticeRepository(),
    Backend.server => ServerNoticeRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeNoticeRepository(),
  },
);

final summonRepositoryProvider = Provider<SummonRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseSummonRepository(),
    Backend.server => ServerSummonRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeSummonRepository(clock: ref.read(clockProvider)),
  },
);

final callRepositoryProvider = Provider<CallRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseCallRepository(),
    Backend.server => ServerCallRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeCallRepository(),
  },
);

final presenceRepositoryProvider = Provider<PresenceRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebasePresenceRepository(),
    Backend.server => ServerPresenceRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakePresenceRepository(
      initial: const {'p-as': Presence.office, 'p-ma': Presence.meeting},
    ),
  },
);

final photoRequestRepositoryProvider = Provider<PhotoRequestRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebasePhotoRequestRepository(),
    Backend.server => ServerPhotoRequestRepository(
      ref.watch(serverApiProvider),
    ),
    Backend.fake => FakePhotoRequestRepository(
      ref.watch(directoryRepositoryProvider),
    ),
  },
);

final audienceRepositoryProvider = Provider<AudienceRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseAudienceRepository(),
    Backend.server => ServerAudienceRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeAudienceRepository(
      ref.watch(agendaRepositoryProvider),
      clock: ref.read(clockProvider),
    ),
  },
);

final instructionRepositoryProvider = Provider<InstructionRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseInstructionRepository(),
    Backend.server => ServerInstructionRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeInstructionRepository(clock: ref.read(clockProvider)),
  },
);

final folderRepositoryProvider = Provider<FolderRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseFolderRepository(),
    Backend.server => ServerFolderRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeFolderRepository(clock: ref.read(clockProvider)),
  },
);

final meetingRepositoryProvider = Provider<MeetingRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseMeetingRepository(),
    Backend.server => ServerMeetingRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeMeetingRepository(clock: ref.read(clockProvider)),
  },
);

final fileRepositoryProvider = Provider<FileRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseFileRepository(
      () => ref.read(currentUserProvider).value?.uid,
    ),
    Backend.server => ServerFileRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeFileRepository(),
  },
);

final speechRepositoryProvider = Provider<SpeechRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseSpeechRepository(),
    Backend.server => ServerSpeechRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeSpeechRepository(clock: ref.read(clockProvider)),
  },
);

final sharedCalendarRepositoryProvider = Provider<SharedCalendarRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseSharedCalendarRepository(
      ref.watch(agendaRepositoryProvider),
      ref.watch(speechRepositoryProvider),
      () => ref.read(currentUserProvider).value?.uid,
    ),
    Backend.server => ServerSharedCalendarRepository(
      ref.watch(serverApiProvider),
    ),
    Backend.fake => FakeSharedCalendarRepository(
      ref.watch(agendaRepositoryProvider),
      ref.watch(meetingRepositoryProvider),
      ref.watch(speechRepositoryProvider),
      () => ref.read(currentUserProvider).value?.uid,
    ),
  },
);

final grantRepositoryProvider = Provider<GrantRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseGrantRepository(),
    Backend.server => ServerGrantRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeGrantRepository(),
  },
);

final preferenceRepositoryProvider = Provider<PreferenceRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebasePreferenceRepository(),
    Backend.server => ServerPreferenceRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakePreferenceRepository(),
  },
);

final currentUserProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).watchUser(),
);

final deviceProfileProvider = FutureProvider<DeviceProfile?>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  if (auth is ServerAuthRepository) {
    final lost = auth.deviceLost.listen((_) => ref.invalidateSelf());
    ref.onDispose(lost.cancel);
  }
  return auth.deviceProfile();
});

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
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseAuditRepository(),
    Backend.server => ServerAuditRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeAuditRepository(clock: ref.read(clockProvider)),
  },
);

final deviceRepositoryProvider = Provider<DeviceRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseDeviceRepository(),
    Backend.server => ServerDeviceRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeDeviceRepository(clock: ref.read(clockProvider)),
  },
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseSettingsRepository(),
    Backend.server => ServerSettingsRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeSettingsRepository(),
  },
);

final organRepositoryProvider = Provider<OrganRepository>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => FirebaseOrganRepository(),
    Backend.server => ServerOrganRepository(ref.watch(serverApiProvider)),
    Backend.fake => FakeOrganRepository(),
  },
);
