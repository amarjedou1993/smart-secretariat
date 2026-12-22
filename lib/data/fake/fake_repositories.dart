import 'dart:async';

import '../models.dart';
import '../repositories.dart';
import 'demo_data.dart';

/// In-memory implementations used before Firebase is connected, in tests and
/// for offline design review. They behave like the real ones (streams that
/// update live), with fictional demo data.

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.profile = DemoData.ministerProfile,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  DeviceProfile? profile;
  final DateTime Function() _clock;
  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _user;
  int _failures = 0;
  DateTime? _lockedUntil;

  static const maxAttempts = 5;
  static const lockDuration = Duration(minutes: 1);

  @override
  AppUser? get currentUser => _user;

  Completer<void>? _restoring;

  /// Behaves like Firebase after a page reload or an app restart: the saved
  /// session only comes back after [delay], and nothing is known before.
  void restoreLater(Duration delay) {
    final saved = _user;
    _user = null;
    final done = _restoring = Completer<void>();
    Timer(delay, () {
      _user = saved;
      done.complete();
    });
  }

  @override
  Stream<AppUser?> watchUser() async* {
    final restoring = _restoring;
    if (restoring != null) await restoring.future;
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<DeviceProfile?> deviceProfile() async => profile;

  void _set(AppUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Future<AppUser> signInWithPin(DeviceProfile profile, String pin) async {
    final now = _clock();
    if (_lockedUntil != null && now.isBefore(_lockedUntil!)) {
      throw const AuthFailure('locked');
    }
    final account = DemoData.pinAccounts[profile.personId];
    if (account == null || account.pin != pin) {
      _failures++;
      if (_failures >= maxAttempts) {
        _lockedUntil = now.add(lockDuration);
        _failures = 0;
        throw const AuthFailure('locked');
      }
      throw const AuthFailure('wrong-pin');
    }
    _failures = 0;
    _set(account.user);
    return account.user;
  }

  @override
  Future<DeviceProfile> enrolDevice(String code) async {
    if (code.trim().toUpperCase() != DemoData.enrolmentCode) {
      throw const AuthFailure('wrong-code');
    }
    return profile = DemoData.ministerProfile;
  }

  @override
  Future<void> forgetDevice() async => profile = null;

  /// Addresses a reset link was sent to (tests read it).
  final resetsSent = <String>[];

  @override
  Future<void> sendPasswordReset(
    String email, {
    String languageCode = 'fr',
  }) async => resetsSent.add(email.trim().toLowerCase());

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    final account = DemoData.emailAccounts[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      throw const AuthFailure('wrong-credentials');
    }
    _set(account.user);
    return account.user;
  }

  @override
  Future<void> signOut() async => _set(null);
}

class FakeDirectoryRepository implements DirectoryRepository {
  final _people = {for (final p in DemoData.people) p.id: p};
  final _categories = {for (final c in DemoData.categories) c.id: c};

  List<StaffCategory> _sortedCategories() =>
      _categories.values.toList()..sort((a, b) => a.order.compareTo(b.order));
  final _changes = StreamController<void>.broadcast();

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  List<Person> _sorted(bool includeInactive) =>
      _people.values.where((p) => includeInactive || p.active).toList()
        ..sort((a, b) {
          final ca = _categories[a.categoryId]?.order ?? 99;
          final cb = _categories[b.categoryId]?.order ?? 99;
          return ca != cb ? ca.compareTo(cb) : a.fullName.compareTo(b.fullName);
        });

  @override
  Stream<List<Person>> watchPeople({bool includeInactive = false}) =>
      _watch(() => _sorted(includeInactive));

  @override
  Stream<List<StaffCategory>> watchCategories() => _watch(_sortedCategories);

  @override
  Stream<List<Directorate>> watchDirectorates() =>
      _watch(() => DemoData.directorates);

  @override
  Future<void> savePerson(Person person) async {
    _people[person.id] = person;
    _changes.add(null);
  }

  @override
  Future<void> setActive(String personId, bool active) async {
    final p = _people[personId];
    if (p == null) return;
    _people[personId] = p.copyWith(active: active);
    _changes.add(null);
  }

  @override
  Future<void> saveCategory(StaffCategory category) async {
    _categories[category.id] = category;
    _changes.add(null);
  }

  @override
  Future<void> deleteCategory(String id) async {
    _categories.remove(id);
    _changes.add(null);
  }
}

class FakeVisitorCategoryRepository implements VisitorCategoryRepository {
  final _items = {for (final c in DemoData.visitorCategories) c.id: c};
  final _changes = StreamController<void>.broadcast();

  List<VisitorCategory> _sorted() =>
      _items.values.toList()..sort((a, b) => b.priority.compareTo(a.priority));

  @override
  Stream<List<VisitorCategory>> watchAll() async* {
    yield _sorted();
    yield* _changes.stream.map((_) => _sorted());
  }

  @override
  Future<void> save(VisitorCategory category) async {
    _items[category.id] = category;
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
    _changes.add(null);
  }
}

class FakeAccountRepository implements AccountRepository {
  final _items = <String, Account>{for (final a in DemoData.accounts) a.uid: a};
  final _changes = StreamController<void>.broadcast();
  int _next = 0;

  List<Account> _sorted() =>
      _items.values.toList()
        ..sort((a, b) => a.displayName.compareTo(b.displayName));

  @override
  Stream<List<Account>> watchAll() async* {
    yield _sorted();
    yield* _changes.stream.map((_) => _sorted());
  }

  Account _add(Account a) {
    _items[a.uid] = a;
    _changes.add(null);
    return a;
  }

  @override
  Future<Account> createDeviceAccount({
    required Person person,
    required Role role,
    required String pin,
  }) async => _add(
    Account(
      uid: 'u-${_next++}',
      displayName: person.fullName,
      initials: person.initials,
      role: role,
      kind: AccountKind.device,
      personId: person.id,
      enrolmentCode: 'CODE${_next.toString().padLeft(2, '0')}',
    ),
  );

  @override
  Future<Account> createDashboardAccount({
    required String displayName,
    required Role role,
    required String email,
    required String password,
    String? personId,
  }) async {
    if (_items.values.any((a) => a.email == email.trim().toLowerCase())) {
      throw const AuthFailure('email-in-use');
    }
    if (password.length < 8) throw const AuthFailure('weak-password');
    final initials = Person(
      id: '',
      fullName: displayName,
      titleFr: '',
      titleAr: '',
      categoryId: '',
      role: role,
    ).initials;
    return _add(
      Account(
        uid: 'u-${_next++}',
        displayName: displayName,
        initials: initials,
        role: role,
        kind: AccountKind.dashboard,
        personId: personId,
        email: email.trim().toLowerCase(),
      ),
    );
  }

  @override
  Future<void> setRole(String uid, Role role) async {
    final a = _items[uid];
    if (a == null) return;
    _add(
      Account(
        uid: a.uid,
        displayName: a.displayName,
        initials: a.initials,
        role: role,
        kind: a.kind,
        personId: a.personId,
        email: a.email,
        enrolmentCode: a.enrolmentCode,
      ),
    );
  }

  @override
  Future<void> revoke(String uid) async {
    _items.remove(uid);
    _changes.add(null);
  }
}
