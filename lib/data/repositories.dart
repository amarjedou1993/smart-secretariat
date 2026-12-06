import 'models.dart';

/// The data layer. Screens only talk to these interfaces, never to Firebase
/// directly, so that the trial can swap Firebase for the ministry's own
/// server (build plan, phase 6) without touching any screen.
///
/// Phase 0 defines accounts and the directory, phase 2 the agenda and the
/// visitors. Summons, instructions and devices are added in their own phases.

class AuthFailure implements Exception {
  const AuthFailure(this.code);

  /// 'wrong-pin', 'wrong-credentials', 'wrong-code', 'not-authorized',
  /// 'email-in-use', 'weak-password', 'locked', 'network'.
  final String code;

  @override
  String toString() => 'AuthFailure($code)';
}

abstract interface class AuthRepository {
  /// Emits the signed-in user, or null when signed out.
  Stream<AppUser?> watchUser();

  AppUser? get currentUser;

  /// The person this device is assigned to, or null on an unassigned
  /// device and on the web dashboard.
  Future<DeviceProfile?> deviceProfile();

  /// Tablet and phone sign-in with the 4-digit PIN of [profile].
  /// Throws [AuthFailure] ('wrong-pin' or 'locked').
  Future<AppUser> signInWithPin(DeviceProfile profile, String pin);

  /// Assigns this tablet to a person with the code shown in the dashboard.
  /// Throws [AuthFailure] ('wrong-code').
  Future<DeviceProfile> enrolDevice(String code);

  /// Forgets the person assigned to this device.
  Future<void> forgetDevice();

  /// Web dashboard sign-in. Throws [AuthFailure] ('wrong-credentials').
  Future<AppUser> signInWithEmail(String email, String password);

  Future<void> signOut();
}

abstract interface class DirectoryRepository {
  Stream<List<Person>> watchPeople({bool includeInactive = false});
  Stream<List<StaffCategory>> watchCategories();
  Stream<List<Directorate>> watchDirectorates();

  Future<void> savePerson(Person person);
  Future<void> setActive(String personId, bool active);

  Future<void> saveCategory(StaffCategory category);
  Future<void> deleteCategory(String id);
}

abstract interface class VisitorCategoryRepository {
  Stream<List<VisitorCategory>> watchAll();
  Future<void> save(VisitorCategory category);
  Future<void> delete(String id);
}

/// Accounts and roles, managed by the super-admin.
abstract interface class AccountRepository {
  Stream<List<Account>> watchAll();

  /// Tablet or phone account signed in with a 4-digit [pin]. Returns the
  /// account with its enrolment code.
  Future<Account> createDeviceAccount({
    required Person person,
    required Role role,
    required String pin,
  });

  /// Dashboard account signed in with e-mail and password.
  Future<Account> createDashboardAccount({
    required String displayName,
    required Role role,
    required String email,
    required String password,
    String? personId,
  });

  Future<void> setRole(String uid, Role role);

  /// Removes the account's access (the sign-in identity remains but has no
  /// profile, so every screen refuses it).
  Future<void> revoke(String uid);
}

/// The agenda of a host (the minister in the pilot).
abstract interface class AgendaRepository {
  /// Appointments of [hostId] starting in [from, to), sorted by start.
  Stream<List<Appointment>> watchRange(
    String hostId,
    DateTime from,
    DateTime to,
  );

  /// Creates the appointment when its id is empty. Returns it with its id.
  Future<Appointment> save(Appointment appointment);

  Future<void> setStatus(String id, AppointmentStatus status);

  /// Moves the appointment and keeps its previous start time.
  Future<void> reschedule(Appointment appointment, DateTime newStart);
}

/// Visitors at reception.
abstract interface class VisitRepository {
  /// Visits of [hostId] that arrived on [day], sorted by queue rank.
  Stream<List<Visit>> watchDay(String hostId, DateTime day);

  /// Creates the visit. Returns it with its id.
  Future<Visit> register(Visit visit);

  Future<void> setStatus(String id, VisitStatus status, {DateTime? at});
  Future<void> setRank(String id, double rank);
}

/// Notices shown in the bell panel of a role.
abstract interface class NoticeRepository {
  /// Newest first.
  Stream<List<Notice>> watch(Role audience);
  Future<void> add(Notice notice);
  Future<void> markRead(String id);
}

/// Summons from the minister to members of staff.
abstract interface class SummonRepository {
  /// Summons created on [day], newest first.
  Stream<List<Summon>> watchDay(DateTime day);
  Future<Summon> send(Summon summon);
  Future<void> setStatus(
    String id,
    SummonStatus status, {
    DateTime? at,
    int? etaMinutes,
  });
}
