import 'package:cloud_firestore/cloud_firestore.dart';

import '../models.dart';
import '../repositories.dart';

/// Firebase agenda, waiting room and notices (demo backend).
///
/// Collections: appointments, visits, notices. Queries use a single field so
/// that no composite index has to be created by hand; the host filter is
/// applied on the device (one ministry, a few dozen documents a day).

class FirebaseAgendaRepository implements AgendaRepository {
  FirebaseAgendaRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('appointments');

  @override
  Stream<List<Appointment>> watchRange(
    String hostId,
    DateTime from,
    DateTime to,
  ) => _col
      .where('start', isGreaterThanOrEqualTo: from)
      .where('start', isLessThan: to)
      .orderBy('start')
      .snapshots()
      .map(
        (s) => s.docs
            .map((d) => Appointment.fromMap(d.id, d.data()))
            .where((a) => a.hostId == hostId)
            .toList(),
      );

  @override
  Future<Appointment> save(Appointment appointment) async {
    final ref = appointment.id.isEmpty ? _col.doc() : _col.doc(appointment.id);
    final a = appointment.copyWith(id: ref.id);
    await ref.set(a.toMap());
    return a;
  }

  @override
  Future<void> setStatus(String id, AppointmentStatus status) =>
      _col.doc(id).update({'status': status.name});

  @override
  Future<void> reschedule(Appointment appointment, DateTime newStart) => _col
      .doc(appointment.id)
      .update({'start': newStart, 'rescheduledFrom': appointment.start});
}

class FirebaseVisitRepository implements VisitRepository {
  FirebaseVisitRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('visits');

  @override
  Future<List<Visit>> fetchRange(
    String hostId,
    DateTime from,
    DateTime to,
  ) async {
    final s = await _col
        .where('arrivedAt', isGreaterThanOrEqualTo: from)
        .where('arrivedAt', isLessThan: to)
        .get();
    return [
      for (final d in s.docs)
        if (Visit.fromMap(d.id, d.data()) case final v when v.hostId == hostId)
          v,
    ];
  }

  @override
  Stream<List<Visit>> watchDay(String hostId, DateTime day) {
    final from = DateTime(day.year, day.month, day.day);
    return _col
        .where('arrivedAt', isGreaterThanOrEqualTo: from)
        .where('arrivedAt', isLessThan: from.add(const Duration(days: 1)))
        .snapshots()
        .map(
          (s) =>
              s.docs
                  .map((d) => Visit.fromMap(d.id, d.data()))
                  .where((v) => v.hostId == hostId)
                  .toList()
                ..sort((a, b) => a.rank.compareTo(b.rank)),
        );
  }

  @override
  Future<Visit> register(Visit visit) async {
    final ref = _col.doc();
    await ref.set(visit.toMap());
    return Visit.fromMap(ref.id, visit.toMap());
  }

  @override
  Future<void> setStatus(String id, VisitStatus status, {DateTime? at}) => _col
      .doc(id)
      .update({'status': status.name, if (at != null) 'admittedAt': at});

  @override
  Future<void> setRank(String id, double rank) =>
      _col.doc(id).update({'rank': rank});
}

class FirebaseNoticeRepository implements NoticeRepository {
  FirebaseNoticeRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('notices');

  @override
  Stream<List<Notice>> watch(Role audience) => _col
      .where('audience', isEqualTo: audience.name)
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => Notice.fromMap(d.id, d.data())).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );

  @override
  Future<void> add(Notice notice) => _col.add(notice.toMap());

  @override
  Future<void> markRead(String id) => _col.doc(id).update({'read': true});
}

class FirebaseSummonRepository implements SummonRepository {
  FirebaseSummonRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection('summons');

  @override
  Future<List<Summon>> fetchRange(DateTime from, DateTime to) async {
    final s = await _col
        .where('createdAt', isGreaterThanOrEqualTo: from)
        .where('createdAt', isLessThan: to)
        .get();
    return [for (final d in s.docs) Summon.fromMap(d.id, d.data())];
  }

  @override
  Stream<List<Summon>> watchDay(DateTime day) {
    final from = DateTime(day.year, day.month, day.day);
    return _col
        .where('createdAt', isGreaterThanOrEqualTo: from)
        .where('createdAt', isLessThan: from.add(const Duration(days: 1)))
        .snapshots()
        .map(
          (s) =>
              s.docs.map((d) => Summon.fromMap(d.id, d.data())).toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  @override
  Future<Summon> send(Summon summon) async {
    final ref = _col.doc();
    await ref.set(summon.toMap());
    return summon.copyWith(id: ref.id);
  }

  @override
  Future<void> setStatus(
    String id,
    SummonStatus status, {
    DateTime? at,
    int? etaMinutes,
  }) => _col.doc(id).update({
    'status': status.name,
    'respondedAt': ?at,
    'etaMinutes': ?etaMinutes,
  });
}

class FirebaseCallRepository implements CallRepository {
  FirebaseCallRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, Object?>> get _col => _db.collection('calls');

  @override
  Stream<List<VoiceCall>> watchSince(DateTime from) => _col
      .where('createdAt', isGreaterThanOrEqualTo: from)
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => VoiceCall.fromMap(d.id, d.data())).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );

  @override
  Stream<VoiceCall?> watch(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? VoiceCall.fromMap(d.id, d.data()!) : null);

  @override
  Future<VoiceCall> start(VoiceCall call) async {
    final ref = _col.doc();
    await ref.set(call.toMap());
    return call.copyWith(id: ref.id);
  }

  @override
  Future<void> answer(String id, Map<String, Object?> sdp, DateTime at) =>
      _db.runTransaction((t) async {
        final d = await t.get(_col.doc(id));
        if (d.data()?['status'] != CallStatus.ringing.name) return;
        t.update(_col.doc(id), {
          'status': CallStatus.accepted.name,
          'answer': sdp,
          'answeredAt': at,
        });
      });

  @override
  Future<void> setStatus(String id, CallStatus status, {DateTime? at}) =>
      _db.runTransaction((t) async {
        final d = await t.get(_col.doc(id));
        final now = d.data()?['status'];
        if (now != CallStatus.ringing.name && now != CallStatus.accepted.name) {
          return;
        }
        t.update(_col.doc(id), {'status': status.name, 'endedAt': ?at});
      });

  @override
  Future<void> addCandidate(
    String id, {
    required bool fromCaller,
    required Map<String, Object?> candidate,
  }) => _col.doc(id).collection('candidates').add({
    ...candidate,
    'side': fromCaller ? 'caller' : 'callee',
  });

  @override
  Stream<List<Map<String, Object?>>> watchCandidates(
    String id, {
    required bool fromCaller,
  }) => _col
      .doc(id)
      .collection('candidates')
      .where('side', isEqualTo: fromCaller ? 'caller' : 'callee')
      .snapshots()
      .map((s) => [for (final d in s.docs) d.data()]);
}
