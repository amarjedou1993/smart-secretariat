import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models.dart';
import '../repositories.dart';
import '../shared_calendar.dart';

/// Speeches, voice notes, permissions and sounds on the demo project.
///
/// Files are kept in Firestore itself (one document each, under its 1 MB
/// limit), so the demo needs no paid storage. The ministry's own server has
/// real file storage.
class FirebaseFileRepository implements FileRepository {
  FirebaseFileRepository(this._uid, {FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  final String? Function() _uid;

  static const _prefix = 'files/';

  @override
  int get maxBytes => 900 * 1024;

  Future<String> _put(
    Uint8List bytes,
    String kind,
    String mime,
    String hostId,
  ) async {
    if (bytes.length > maxBytes) throw const ServerFailure('too-large', 413);
    final ref = _db.collection('files').doc();
    await ref.set({
      'kind': kind,
      'mime': mime,
      'hostId': hostId,
      'by': _uid(),
      'at': FieldValue.serverTimestamp(),
      'data': Blob(bytes),
    });
    return '$_prefix${ref.id}';
  }

  @override
  Future<String> storeSpeech(Uint8List pdf, String hostId) =>
      _put(pdf, 'speech', 'application/pdf', hostId);

  @override
  Future<String> storeVoice(Uint8List sound, String mime, String hostId) =>
      _put(sound, 'voice', mime, hostId);

  @override
  Future<Uint8List> read(String address) async {
    if (!address.startsWith(_prefix)) {
      throw ArgumentError.value(address, 'address');
    }
    final d = await _db.doc(address).get();
    final data = d.data()?['data'];
    if (data is! Blob) throw const ServerFailure('not-found', 404);
    return data.bytes;
  }
}

class FirebaseSpeechRepository implements SpeechRepository {
  FirebaseSpeechRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('speeches');

  @override
  Stream<List<Speech>> watch(String hostId) => _col
      .where('hostId', isEqualTo: hostId)
      .snapshots()
      .map(
        (s) =>
            [for (final d in s.docs) Speech.fromMap(d.id, d.data())]
              ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt)),
      );

  @override
  Future<Speech> add(Speech s) async {
    final before = await _col.where('hostId', isEqualTo: s.hostId).get();
    final numbers = [
      0,
      for (final d in before.docs)
        if (Speech.fromMap(d.id, d.data()) case final o
            when o.eventId == s.eventId)
          o.number,
    ]..sort();
    final ref = _col.doc();
    final m = {...s.toMap(), 'number': numbers.last + 1};
    await ref.set(m);
    return Speech.fromMap(ref.id, m);
  }

  @override
  Future<void> remove(Speech s) =>
      (_db.batch()
            ..delete(_col.doc(s.id))
            ..delete(_db.doc(s.file)))
          .commit();
}

class FirebaseSharedCalendarRepository implements SharedCalendarRepository {
  FirebaseSharedCalendarRepository(
    this._agenda,
    this._speeches,
    this._uid, {
    FirebaseFirestore? db,
  }) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  final AgendaRepository _agenda;
  final SpeechRepository _speeches;
  final String? Function() _uid;

  @override
  Stream<List<SharedEvent>> watch(
    String hostId,
    DateTime from,
    DateTime to, {
    required Set<Grant> grants,
  }) => combine3(
    _agenda.watchRange(hostId, from, to),
    _db
        .collection('meetings')
        .where('hostId', isEqualTo: hostId)
        .snapshots()
        .map((s) => [for (final d in s.docs) Meeting.fromMap(d.id, d.data())]),
    grants.contains(Grant(Permission.speeches, Office.fromHost(hostId)))
        ? _speeches.watch(hostId)
        : Stream.value(const <Speech>[]),
    (a, m, s) => sharedCalendar(
      hostId,
      a,
      m,
      s,
      grants: grants,
      from: from,
      to: to,
      uid: _uid(),
    ),
  );
}

/// grants/{personId} { items: ['speeches:minister', …] }.
class FirebaseGrantRepository implements GrantRepository {
  FirebaseGrantRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('grants');

  static Set<Grant> _read(Map<String, Object?>? m) => {
    for (final k in (m?['items'] as List?) ?? const []) ?Grant.parse('$k'),
  };

  @override
  Stream<Map<String, Set<Grant>>> watchAll() => _col.snapshots().map(
    (s) => {for (final d in s.docs) d.id: _read(d.data())},
  );

  @override
  Stream<Set<Grant>> watchMine(String personId) =>
      _col.doc(personId).snapshots().map((d) => _read(d.data()));

  @override
  Future<void> save(String personId, Set<Grant> grants) =>
      _col.doc(personId).set({
        'items': [for (final g in grants) g.key]..sort(),
      });
}

/// preferences/{uid} { sounds: { meeting: 'crystal' }, cleared: { call_x: 1 } }.
class FirebasePreferenceRepository implements PreferenceRepository {
  FirebasePreferenceRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Stream<Map<AlertType, String>> watchSounds(String uid) => _db
      .collection('preferences')
      .doc(uid)
      .snapshots()
      .map((d) => soundsFrom(d.data()?['sounds']));

  @override
  Future<void> saveSounds(String uid, Map<AlertType, String> sounds) =>
      _db.collection('preferences').doc(uid).set({
        'sounds': {for (final e in sounds.entries) e.key.name: e.value},
      }, SetOptions(mergeFields: ['sounds']));

  @override
  Stream<Map<String, int>> watchCleared(String uid) => _db
      .collection('preferences')
      .doc(uid)
      .snapshots()
      .map((d) => clearedFrom(d.data()?['cleared']));

  @override
  Future<void> clear(String uid, Map<String, int> items) => _db
      .collection('preferences')
      .doc(uid)
      .set({'cleared': items}, SetOptions(merge: true));
}
