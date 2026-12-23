import 'package:cloud_firestore/cloud_firestore.dart';

import '../models.dart';
import '../repositories.dart';

/// Firebase presence, photo requests and audience requests (demo backend).
/// Collections: presence/{personId}, photoRequests/{personId}, audiences.

class FirebasePresenceRepository implements PresenceRepository {
  FirebasePresenceRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Stream<Map<String, Presence>> watchAll() => _db
      .collection('presence')
      .snapshots()
      .map(
        (s) => {
          for (final d in s.docs)
            if (Presence.values.any((p) => p.name == d.data()['status']))
              d.id: Presence.values.byName(d.data()['status'] as String),
        },
      );

  @override
  Future<void> set(String personId, Presence presence) =>
      _db.collection('presence').doc(personId).set({
        'status': presence.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}

class FirebasePhotoRequestRepository implements PhotoRequestRepository {
  FirebasePhotoRequestRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('photoRequests');

  @override
  Stream<List<PhotoRequest>> watchAll() => _col.snapshots().map(
    (s) =>
        s.docs.map((d) => PhotoRequest.fromMap(d.data())).toList()
          ..sort((a, b) => a.requestedAt.compareTo(b.requestedAt)),
  );

  @override
  Stream<PhotoRequest?> watch(String personId) => _col
      .doc(personId)
      .snapshots()
      .map((d) => d.exists ? PhotoRequest.fromMap(d.data()!) : null);

  @override
  Future<void> submit(PhotoRequest request) =>
      _col.doc(request.personId).set(request.toMap());

  @override
  Future<void> approve(PhotoRequest request) {
    final batch = _db.batch()
      ..update(_db.collection('people').doc(request.personId), {
        'photoUrl': request.photo,
      })
      ..delete(_col.doc(request.personId));
    return batch.commit();
  }

  @override
  Future<void> reject(String personId) => _col.doc(personId).delete();
}

class FirebaseAudienceRepository implements AudienceRepository {
  FirebaseAudienceRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('audiences');

  List<AudienceRequest> _read(QuerySnapshot<Map<String, Object?>> s) =>
      s.docs.map((d) => AudienceRequest.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Stream<List<AudienceRequest>> watchAll() => _col
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map(_read);

  @override
  Stream<List<AudienceRequest>> watchMine(String uid) =>
      _col.where('fromUid', isEqualTo: uid).snapshots().map(_read);

  @override
  Future<AudienceRequest> create(AudienceRequest request) async {
    final ref = _col.doc();
    await ref.set(request.toMap());
    return request.copyWith(id: ref.id);
  }

  @override
  Future<void> update(AudienceRequest request) =>
      _col.doc(request.id).set(request.toMap());

  @override
  Future<Appointment> schedule(
    AudienceRequest request,
    Appointment appointment,
  ) async {
    final ref = _db.collection('appointments').doc();
    final a = appointment.copyWith(id: ref.id);
    final batch = _db.batch()
      ..set(ref, a.toMap())
      ..set(
        _col.doc(request.id),
        request.copyWith(appointmentId: ref.id).toMap(),
      );
    await batch.commit();
    return a;
  }
}

class FirebaseInstructionRepository implements InstructionRepository {
  FirebaseInstructionRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('instructions');

  List<Instruction> _read(QuerySnapshot<Map<String, Object?>> s) =>
      s.docs.map((d) => Instruction.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Stream<List<Instruction>> watchAll() => _col
      .orderBy('createdAt', descending: true)
      .limit(300)
      .snapshots()
      .map(_read);

  @override
  Stream<List<Instruction>> watchFor(String personId) =>
      _col.where('toPersonId', isEqualTo: personId).snapshots().map(_read);

  @override
  Future<List<Instruction>> send(List<Instruction> instructions) async {
    final batch = _db.batch();
    final out = <Instruction>[];
    for (final i in instructions) {
      final ref = _col.doc();
      final withId = i.copyWith(id: ref.id);
      batch.set(ref, withId.toMap());
      out.add(withId);
    }
    await batch.commit();
    return out;
  }

  @override
  Future<void> update(Instruction instruction) =>
      // Only what moves: the person it is for may write nothing else.
      _col.doc(instruction.id).update({
        'status': instruction.status.name,
        'progressNote': instruction.progressNote,
        'reviewNote': instruction.reviewNote,
        'updatedAt': instruction.updatedAt,
      });
}

/// Collection folders: the paper parapheurs.
class FirebaseFolderRepository implements FolderRepository {
  FirebaseFolderRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('folders');

  List<SignFolder> _read(QuerySnapshot<Map<String, Object?>> s) =>
      s.docs.map((d) => SignFolder.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

  @override
  Stream<List<SignFolder>> watchAll() => _col
      .orderBy('receivedAt', descending: true)
      .limit(300)
      .snapshots()
      .map(_read);

  @override
  Stream<List<SignFolder>> watchFrom(String directorateId) => _col
      .where('fromDirectorateId', isEqualTo: directorateId)
      .snapshots()
      .map(_read);

  @override
  Future<SignFolder> save(SignFolder folder) async {
    final ref = folder.id.isEmpty ? _col.doc() : _col.doc(folder.id);
    final f = folder.copyWith(id: ref.id);
    await ref.set(f.toMap());
    return f;
  }
}

/// Collection meetings: one document per meeting, invitees inside it
/// (inviteeIds lets each person query their own).
class FirebaseMeetingRepository implements MeetingRepository {
  FirebaseMeetingRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('meetings');

  List<Meeting> _read(QuerySnapshot<Map<String, Object?>> s) =>
      s.docs.map((d) => Meeting.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  @override
  Stream<List<Meeting>> watchAll() =>
      _col.orderBy('start', descending: true).limit(200).snapshots().map(_read);

  @override
  Stream<List<Meeting>> watchFor(String personId) =>
      _col.where('inviteeIds', arrayContains: personId).snapshots().map(_read);

  @override
  Future<Meeting> save(Meeting meeting) async {
    final ref = meeting.id.isEmpty ? _col.doc() : _col.doc(meeting.id);
    final m = meeting.copyWith(id: ref.id);
    await ref.set(m.toMap());
    return m;
  }

  /// In a transaction, so two invitees answering at once both count.
  @override
  Future<void> respond(String meetingId, MeetingInvitee answer) =>
      _db.runTransaction((tx) async {
        final ref = _col.doc(meetingId);
        final snap = await tx.get(ref);
        final data = snap.data();
        if (data == null) return;
        final m = Meeting.fromMap(snap.id, data);
        tx.update(ref, {
          'invitees': [
            for (final i in m.invitees)
              (i.personId == answer.personId ? answer : i).toMap(),
          ],
        });
      });
}

class FirebaseAuditRepository implements AuditRepository {
  FirebaseAuditRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col => _db.collection('audit');

  @override
  Stream<List<AuditEntry>> watchRecent({int limit = 500}) => _col
      .orderBy('at', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (s) => s.docs.map((d) => AuditEntry.fromMap(d.id, d.data())).toList(),
      );

  @override
  Future<void> add(AuditEntry entry) => _col.add(entry.toMap());
}

class FirebaseDeviceRepository implements DeviceRepository {
  FirebaseDeviceRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('devices');

  @override
  Stream<List<DeviceStatus>> watchAll() => _col.snapshots().map(
    (s) =>
        s.docs.map((d) => DeviceStatus.fromMap(d.id, d.data())).toList()
          ..sort((a, b) => a.name.compareTo(b.name)),
  );

  @override
  Future<void> report(DeviceStatus status) =>
      _col.doc(status.uid).set(status.toMap());
}

class FirebaseSettingsRepository implements SettingsRepository {
  FirebaseSettingsRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, Object?>> get _doc =>
      _db.collection('meta').doc('settings');

  @override
  Stream<AppSettings> watch() =>
      _doc.snapshots().map((s) => AppSettings.fromMap(s.data()));

  @override
  Future<void> save(AppSettings settings) => _doc.set(settings.toMap());

  @override
  Stream<DateTime?> watchBackup() => _db
      .collection('meta')
      .doc('backup')
      .snapshots()
      .map((s) => (s.data()?['at'] as Timestamp?)?.toDate());
}

class FirebaseOrganRepository implements OrganRepository {
  FirebaseOrganRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('organs');

  @override
  Stream<List<Organ>> watchAll() => _col.snapshots().map(
    (s) =>
        s.docs.map((d) => Organ.fromMap(d.id, d.data())).toList()
          ..sort((a, b) => a.nameFr.compareTo(b.nameFr)),
  );

  @override
  Future<Organ> save(Organ organ) async {
    final ref = organ.id.isEmpty ? _col.doc() : _col.doc(organ.id);
    await ref.set(organ.toMap());
    return Organ.fromMap(ref.id, organ.toMap());
  }
}
