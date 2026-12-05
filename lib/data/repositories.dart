import 'models.dart';

/// The data layer. Screens only talk to these interfaces, never to Firebase
/// directly, so that the trial can swap Firebase for the ministry's own
/// server (build plan, phase 6) without touching any screen.
///
/// Phase 0 defines accounts and the directory. Agenda, visitors, summons,
/// instructions and devices are added in their own phases.

class AuthFailure implements Exception {
  const AuthFailure(this.code);

  /// 'wrong-pin', 'wrong-credentials', 'locked', 'network'.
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
