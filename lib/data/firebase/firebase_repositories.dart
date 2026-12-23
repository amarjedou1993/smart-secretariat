import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake/demo_data.dart';
import '../fake/demo_history.dart';
import '../fake/demo_reception.dart';
import '../models.dart';
import '../repositories.dart';

/// Firebase implementations of the data layer (demo backend).
///
/// Collections: users/{uid} (role, personId, displayName, initials),
/// people, staffCategories, directorates, visitorCategories, meta/bootstrap.
/// The on-premise trial replaces this file; screens never see Firebase.

Role _role(Object? name) =>
    Role.values.firstWhere((r) => r.name == name, orElse: () => Role.reception);

/// Password of a device account, derived from the person and the PIN. The
/// demo relies on Firebase's sign-in throttling; the on-premise server (phase
/// 6) checks PINs itself with a proper lockout.
String devicePassword(String personId, String pin) =>
    'pin:$pin:$personId:smart-secretariat';

const _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
String _randomCode(Random r, int n) => List.generate(
  n,
  (_) => _codeAlphabet[r.nextInt(_codeAlphabet.length)],
).join();

const _profileKey = 'deviceProfile';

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
    final user = AppUser(
      uid: u.uid,
      personId: (m['personId'] as String?) ?? '',
      displayName: (m['displayName'] as String?) ?? (u.email ?? ''),
      initials: (m['initials'] as String?) ?? '',
      role: _role(m['role']),
      email: u.email,
    );
    if (user.role == Role.superAdmin) {
      unawaited(_seedDemoAgendaOnce());
      unawaited(_syncDemoPortraits());
      unawaited(_seedDemoFoldersOnce());
      unawaited(_seedDemoHistoryOnce());
    }
    return user;
  }

  /// Demo project only: fills the agenda of the current week once, so the
  /// demo never opens on an empty agenda. Names are fictional.
  Future<void> _seedDemoAgendaOnce() async {
    try {
      final marker = _db.collection('meta').doc('demoAgenda');
      if ((await marker.get()).exists) return;
      final batch = _db.batch()
        ..set(marker, {'at': FieldValue.serverTimestamp()});
      for (final a in DemoReception.appointments(DateTime.now())) {
        batch.set(_db.collection('appointments').doc(), a.toMap());
      }
      await batch.commit();
    } on FirebaseException {
      // Rules not updated yet: the agenda simply starts empty.
    }
  }

  /// Demo project only: puts a few fictional parapheurs on the minister's
  /// desk the first time, so « Courrier à signer » never opens empty.
  Future<void> _seedDemoFoldersOnce() async {
    try {
      final col = _db.collection('folders');
      if ((await col.limit(1).get()).docs.isNotEmpty) return;
      final batch = _db.batch();
      for (final f in DemoData.folders(DateTime.now())) {
        batch.set(col.doc(f.id), f.toMap());
      }
      await batch.commit();
    } on FirebaseException {
      // Rules not updated yet: the list simply starts empty.
    }
  }

  /// Demo project only: two months of fictional past activity (visits,
  /// summons, finished instructions, signed folders), so the performance
  /// dashboard has figures. Once: the first history visit is the marker.
  /// Audience requests are left out (only their author may create them).
  Future<void> _seedDemoHistoryOnce() async {
    try {
      final h = DemoHistory.build(DateTime.now());
      if (h.visits.isEmpty) return;
      final marker = _db.collection('visits').doc(h.visits.first.id);
      if ((await marker.get()).exists) return;
      final writes = <(String, String, Map<String, Object?>)>[
        for (final x in h.summons) ('summons', x.id, x.toMap()),
        for (final x in h.instructions) ('instructions', x.id, x.toMap()),
        for (final x in h.folders) ('folders', x.id, x.toMap()),
        // The marker last: an interrupted seed is simply redone.
        for (final x in h.visits.reversed) ('visits', x.id, x.toMap()),
      ];
      for (var i = 0; i < writes.length; i += 400) {
        final batch = _db.batch();
        for (final (col, id, data) in writes.skip(i).take(400)) {
          batch.set(_db.collection(col).doc(id), data);
        }
        await batch.commit();
      }
    } on FirebaseException {
      // Not allowed or offline: the dashboard shows real activity only.
    }
  }

  /// Demo project only: gives the fictional demo people their bundled
  /// portraits and adds demo people that came after the first seeding.
  /// A person someone already edited (other name, own photo) is left alone.
  Future<void> _syncDemoPortraits() async {
    try {
      final people = _db.collection('people');
      final batch = _db.batch();
      var changes = 0;
      for (final p in DemoData.people) {
        final doc = await people.doc(p.id).get();
        final m = doc.data();
        if (m == null) {
          batch.set(people.doc(p.id), p.toMap());
          changes++;
        } else if (m['photoUrl'] == null &&
            m['fullName'] == p.fullName &&
            p.photoUrl != null) {
          batch.update(people.doc(p.id), {'photoUrl': p.photoUrl});
          changes++;
        }
      }
      if (changes > 0) await batch.commit();
    } on FirebaseException {
      // Not allowed or offline: the directory keeps its initials.
    }
  }

  @override
  Future<DeviceProfile?> deviceProfile() async {
    final raw = (await SharedPreferences.getInstance()).getString(_profileKey);
    return raw == null
        ? null
        : DeviceProfile.fromMap(
            (jsonDecode(raw) as Map).cast<String, Object?>(),
          );
  }

  @override
  Future<DeviceProfile> enrolDevice(String code) async {
    final id = code.trim().toUpperCase();
    if (id.isEmpty) throw const AuthFailure('wrong-code');
    try {
      final doc = await _db.collection('deviceCodes').doc(id).get();
      final m = doc.data();
      if (m == null) throw const AuthFailure('wrong-code');
      final profile = DeviceProfile.fromMap(m);
      await (await SharedPreferences.getInstance()).setString(
        _profileKey,
        jsonEncode(profile.toMap()),
      );
      return profile;
    } on FirebaseException catch (e) {
      throw AuthFailure(e.code == 'unavailable' ? 'network' : 'wrong-code');
    }
  }

  @override
  Future<void> forgetDevice() async {
    await _auth.signOut();
    await (await SharedPreferences.getInstance()).remove(_profileKey);
  }

  @override
  Future<AppUser> signInWithPin(DeviceProfile profile, String pin) async {
    final email = profile.authEmail;
    if (email == null) throw const AuthFailure('wrong-code');
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: devicePassword(profile.personId, pin),
      );
      final app = await _load(cred.user!);
      if (app == null) {
        await _auth.signOut();
        throw const AuthFailure('not-authorized');
      }
      _current = app;
      return app;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(switch (e.code) {
        'too-many-requests' => 'locked',
        'network-request-failed' => 'network',
        _ => 'wrong-pin',
      });
    }
  }

  @override
  Future<void> sendPasswordReset(
    String email, {
    String languageCode = 'fr',
  }) async {
    try {
      await _auth.setLanguageCode(languageCode);
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'network-request-failed':
          throw const AuthFailure('network');
        case 'too-many-requests':
          throw const AuthFailure('too-many');
        default:
          // user-not-found, invalid-email…: same answer as a success.
          return;
      }
    }
  }

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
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
      throw AuthFailure(
        e.code == 'network-request-failed' ? 'network' : 'wrong-credentials',
      );
    }
  }

  /// The very first account to sign in on a fresh project becomes the
  /// super-administrator and loads the demo data. The security rules allow
  /// this exactly once (meta/bootstrap).
  Future<AppUser?> _bootstrap(User user) async {
    try {
      final boot = await _db.collection('meta').doc('bootstrap').get();
      if (boot.exists) return null;
      final app = AppUser(
        uid: user.uid,
        personId: 'admin',
        displayName: 'Super-administrateur',
        initials: 'SA',
        role: Role.superAdmin,
        email: user.email,
      );
      final batch = _db.batch()
        ..set(_db.collection('users').doc(user.uid), {
          'role': app.role.name,
          'personId': app.personId,
          'displayName': app.displayName,
          'initials': app.initials,
          'email': user.email,
        })
        ..set(_db.collection('meta').doc('bootstrap'), {
          'by': user.uid,
          'at': FieldValue.serverTimestamp(),
        });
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
  FirebaseDirectoryRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Stream<List<Person>> watchPeople({bool includeInactive = false}) {
    Query<Map<String, dynamic>> q = _db.collection('people');
    if (!includeInactive) q = q.where('active', isEqualTo: true);
    return q.snapshots().map(
      (s) =>
          s.docs
              .map((d) => _withDemoPortrait(Person.fromMap(d.id, d.data())))
              .toList()
            ..sort((a, b) => a.fullName.compareTo(b.fullName)),
    );
  }

  @override
  Stream<List<StaffCategory>> watchCategories() => _db
      .collection('staffCategories')
      .orderBy('order')
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => StaffCategory.fromMap(d.id, d.data())).toList(),
      );

  @override
  Stream<List<Directorate>> watchDirectorates() => _db
      .collection('directorates')
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => Directorate.fromMap(d.id, d.data())).toList()
              ..sort((a, b) => a.order.compareTo(b.order)),
      );

  @override
  Future<void> savePerson(Person person) =>
      _db.collection('people').doc(person.id).set(person.toMap());

  @override
  Future<void> setActive(String personId, bool active) =>
      _db.collection('people').doc(personId).update({'active': active});

  @override
  Future<void> saveCategory(StaffCategory category) =>
      _db.collection('staffCategories').doc(category.id).set(category.toMap());

  @override
  Future<void> deleteCategory(String id) =>
      _db.collection('staffCategories').doc(id).delete();
}

class FirebaseVisitorCategoryRepository implements VisitorCategoryRepository {
  FirebaseVisitorCategoryRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Stream<List<VisitorCategory>> watchAll() => _db
      .collection('visitorCategories')
      .orderBy('priority', descending: true)
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => VisitorCategory.fromMap(d.id, d.data())).toList(),
      );

  @override
  Future<void> save(VisitorCategory category) => _db
      .collection('visitorCategories')
      .doc(category.id)
      .set(category.toMap());

  @override
  Future<void> delete(String id) =>
      _db.collection('visitorCategories').doc(id).delete();
}

class FirebaseAccountRepository implements AccountRepository {
  FirebaseAccountRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  final _random = Random.secure();

  /// A second Firebase app creates the new sign-in identities, so that the
  /// super-admin stays signed in on the main one.
  Future<FirebaseAuth> _creatorAuth() async {
    final main = Firebase.app();
    final app =
        Firebase.apps.where((a) => a.name == 'accounts').firstOrNull ??
        await Firebase.initializeApp(name: 'accounts', options: main.options);
    return FirebaseAuth.instanceFor(app: app);
  }

  Account _fromDoc(String uid, Map<String, dynamic> m) => Account(
    uid: uid,
    displayName: (m['displayName'] as String?) ?? '',
    initials: (m['initials'] as String?) ?? '',
    role: _role(m['role']),
    kind: m['kind'] == 'device' ? AccountKind.device : AccountKind.dashboard,
    personId: m['personId'] as String?,
    email: m['kind'] == 'device' ? null : m['email'] as String?,
    enrolmentCode: m['enrolmentCode'] as String?,
  );

  @override
  Stream<List<Account>> watchAll() => _db
      .collection('users')
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => _fromDoc(d.id, d.data())).toList()
              ..sort((a, b) => a.displayName.compareTo(b.displayName)),
      );

  Future<String> _createIdentity(String email, String password) async {
    final auth = await _creatorAuth();
    try {
      final cred = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return cred.user!.uid;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(switch (e.code) {
        'email-already-in-use' => 'email-in-use',
        'weak-password' => 'weak-password',
        'invalid-email' => 'invalid-email',
        'network-request-failed' => 'network',
        _ => 'failed',
      });
    } finally {
      await auth.signOut();
    }
  }

  @override
  Future<Account> createDeviceAccount({
    required Person person,
    required Role role,
    required String pin,
  }) async {
    final email =
        'device-${person.id.toLowerCase()}-${_randomCode(_random, 4).toLowerCase()}@devices.smart-secretariat.app';
    final uid = await _createIdentity(email, devicePassword(person.id, pin));
    final code = _randomCode(_random, 6);
    final profile = DeviceProfile(
      personId: person.id,
      displayName: person.fullName,
      initials: person.initials,
      authEmail: email,
    );
    final batch = _db.batch()
      ..set(_db.collection('users').doc(uid), {
        'role': role.name,
        'personId': person.id,
        'displayName': person.fullName,
        'initials': person.initials,
        'email': email,
        'kind': 'device',
        'enrolmentCode': code,
      })
      ..set(_db.collection('deviceCodes').doc(code), profile.toMap());
    await batch.commit();
    return Account(
      uid: uid,
      displayName: person.fullName,
      initials: person.initials,
      role: role,
      kind: AccountKind.device,
      personId: person.id,
      enrolmentCode: code,
    );
  }

  @override
  Future<Account> createDashboardAccount({
    required String displayName,
    required Role role,
    required String email,
    required String password,
    String? personId,
  }) async {
    final clean = email.trim().toLowerCase();
    final uid = await _createIdentity(clean, password);
    final initials = Person(
      id: '',
      fullName: displayName,
      titleFr: '',
      titleAr: '',
      categoryId: '',
      role: role,
    ).initials;
    await _db.collection('users').doc(uid).set({
      'role': role.name,
      'personId': personId ?? '',
      'displayName': displayName,
      'initials': initials,
      'email': clean,
      'kind': 'dashboard',
    });
    return Account(
      uid: uid,
      displayName: displayName,
      initials: initials,
      role: role,
      kind: AccountKind.dashboard,
      personId: personId,
      email: clean,
    );
  }

  @override
  Future<void> setRole(String uid, Role role) =>
      _db.collection('users').doc(uid).update({'role': role.name});

  @override
  Future<void> revoke(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    final code = doc.data()?['enrolmentCode'] as String?;
    final batch = _db.batch()..delete(_db.collection('users').doc(uid));
    if (code != null) batch.delete(_db.collection('deviceCodes').doc(code));
    await batch.commit();
  }
}

/// Demo project only: a fictional demo person without a photo shows the
/// bundled portrait on every device, whoever is signed in (the stored record
/// is only updated when the super-admin signs in). A renamed person or one
/// with their own photo is left as it is.
final _demoPortraits = {
  for (final p in DemoData.people)
    if (p.photoUrl != null) p.id: (p.fullName, p.photoUrl!),
};

Person _withDemoPortrait(Person p) {
  if (p.photoUrl != null) return p;
  final demo = _demoPortraits[p.id];
  if (demo == null || demo.$1 != p.fullName) return p;
  return p.copyWith(photoUrl: demo.$2);
}
