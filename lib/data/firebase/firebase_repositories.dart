import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../fake/demo_data.dart';
import '../models.dart';
import '../repositories.dart';

/// Firebase implementations of the data layer (demo backend).
///
/// Collections: users/{uid} (role, personId, displayName, initials),
/// people, staffCategories, directorates, visitorCategories, meta/bootstrap.
/// The on-premise trial replaces this file; screens never see Firebase.

Role _role(Object? name) => Role.values.firstWhere((r) => r.name == name, orElse: () => Role.reception);

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  AppUser? _current;

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> watchUser() => _auth.authStateChanges().asyncMap((u) async {
    _current = u == null ? null : await _load(u);
    return _current;
  });

  Future<AppUser?> _load(User u) async {
    final doc = await _db.collection('users').doc(u.uid).get();
    final m = doc.data();
    if (m == null) return null;
    return AppUser(
      uid: u.uid,
      personId: (m['personId'] as String?) ?? '',
      displayName: (m['displayName'] as String?) ?? (u.email ?? ''),
      initials: (m['initials'] as String?) ?? '',
      role: _role(m['role']),
    );
  }

  /// Device (PIN) accounts arrive in phase 1 with device enrolment.
  @override
  Future<DeviceProfile?> deviceProfile() async => null;

  @override
  Future<AppUser> signInWithPin(DeviceProfile profile, String pin) => throw const AuthFailure('wrong-pin');

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      final user = cred.user!;
      var app = await _load(user);
      app ??= await _bootstrap(user);
      if (app == null) {
        await _auth.signOut();
        throw const AuthFailure('not-authorized');
      }
      _current = app;
      return app;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.code == 'network-request-failed' ? 'network' : 'wrong-credentials');
    }
  }

  /// The very first account to sign in on a fresh project becomes the
  /// super-administrator and loads the demo data. The security rules allow
  /// this exactly once (meta/bootstrap).
  Future<AppUser?> _bootstrap(User user) async {
    try {
      final boot = await _db.collection('meta').doc('bootstrap').get();
      if (boot.exists) return null;
      final app = AppUser(uid: user.uid, personId: 'admin', displayName: 'Super-administrateur', initials: 'SA', role: Role.superAdmin);
      final batch = _db.batch()
        ..set(_db.collection('users').doc(user.uid), {
          'role': app.role.name,
          'personId': app.personId,
          'displayName': app.displayName,
          'initials': app.initials,
          'email': user.email,
        })
        ..set(_db.collection('meta').doc('bootstrap'), {'by': user.uid, 'at': FieldValue.serverTimestamp()});
      await batch.commit();
      final seed = _db.batch();
      for (final c in DemoData.categories) {
        seed.set(_db.collection('staffCategories').doc(c.id), c.toMap());
      }
      for (final d in DemoData.directorates) {
        seed.set(_db.collection('directorates').doc(d.id), d.toMap());
      }
      for (final p in DemoData.people) {
        seed.set(_db.collection('people').doc(p.id), p.toMap());
      }
      for (final v in DemoData.visitorCategories) {
        seed.set(_db.collection('visitorCategories').doc(v.id), v.toMap());
      }
      await seed.commit();
      return app;
    } on FirebaseException {
      return null;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

class FirebaseDirectoryRepository implements DirectoryRepository {
  FirebaseDirectoryRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Stream<List<Person>> watchPeople({bool includeInactive = false}) {
    Query<Map<String, dynamic>> q = _db.collection('people');
    if (!includeInactive) q = q.where('active', isEqualTo: true);
    return q.snapshots().map(
      (s) => s.docs.map((d) => Person.fromMap(d.id, d.data())).toList()..sort((a, b) => a.fullName.compareTo(b.fullName)),
    );
  }

  @override
  Stream<List<StaffCategory>> watchCategories() => _db
      .collection('staffCategories')
      .orderBy('order')
      .snapshots()
      .map((s) => s.docs.map((d) => StaffCategory.fromMap(d.id, d.data())).toList());

  @override
  Stream<List<Directorate>> watchDirectorates() =>
      _db.collection('directorates').snapshots().map((s) => s.docs.map((d) => Directorate.fromMap(d.id, d.data())).toList());

  @override
  Future<void> savePerson(Person person) => _db.collection('people').doc(person.id).set(person.toMap());

  @override
  Future<void> setActive(String personId, bool active) => _db.collection('people').doc(personId).update({'active': active});

  @override
  Future<void> saveCategory(StaffCategory category) => _db.collection('staffCategories').doc(category.id).set(category.toMap());

  @override
  Future<void> deleteCategory(String id) => _db.collection('staffCategories').doc(id).delete();
}

class FirebaseVisitorCategoryRepository implements VisitorCategoryRepository {
  FirebaseVisitorCategoryRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Stream<List<VisitorCategory>> watchAll() => _db
      .collection('visitorCategories')
      .orderBy('priority', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => VisitorCategory.fromMap(d.id, d.data())).toList());

  @override
  Future<void> save(VisitorCategory category) => _db.collection('visitorCategories').doc(category.id).set(category.toMap());

  @override
  Future<void> delete(String id) => _db.collection('visitorCategories').doc(id).delete();
}
