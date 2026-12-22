import 'dart:async';

import '../models.dart';
import '../repositories.dart';
import 'demo_history.dart';
import 'demo_reception.dart';

/// In-memory agenda, waiting room and notices, filled with demo data around
/// the current time.

class _Store<T> {
  _Store(Iterable<T> items, this.idOf)
    : map = {for (final i in items) idOf(i): i};
  final Map<String, T> map;
  final String Function(T) idOf;
  final _changes = StreamController<void>.broadcast();
  int _next = 0;

  String newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_next++}';

  void put(T item) {
    map[idOf(item)] = item;
    _changes.add(null);
  }

  Stream<R> watch<R>(R Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }
}

class FakeAgendaRepository implements AgendaRepository {
  FakeAgendaRepository({DateTime Function()? clock, bool demo = true})
    : _store = _Store(
        demo ? DemoReception.appointments((clock ?? DateTime.now)()) : const [],
        (a) => a.id,
      );

  final _Store<Appointment> _store;

  @override
  Stream<List<Appointment>> watchRange(
    String hostId,
    DateTime from,
    DateTime to,
  ) => _store.watch(
    () =>
        _store.map.values
            .where(
              (a) =>
                  a.hostId == hostId &&
                  !a.start.isBefore(from) &&
                  a.start.isBefore(to),
            )
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start)),
  );

  @override
  Future<Appointment> save(Appointment appointment) async {
    final a = appointment.id.isEmpty
        ? appointment.copyWith(id: _store.newId('a'))
        : appointment;
    _store.put(a);
    return a;
  }

  @override
  Future<void> setStatus(String id, AppointmentStatus status) async {
    final a = _store.map[id];
    if (a != null) _store.put(a.copyWith(status: status));
  }

  @override
  Future<void> reschedule(Appointment appointment, DateTime newStart) async {
    final a = _store.map[appointment.id] ?? appointment;
    _store.put(a.copyWith(start: newStart, rescheduledFrom: a.start));
  }
}

class FakeVisitRepository implements VisitRepository {
  FakeVisitRepository({DateTime Function()? clock, bool demo = true})
    : _store = _Store(
        demo
            ? [
                ...DemoReception.visits((clock ?? DateTime.now)()),
                ...DemoHistory.of((clock ?? DateTime.now)()).visits,
              ]
            : const [],
        (v) => v.id,
      );

  final _Store<Visit> _store;

  @override
  Future<List<Visit>> fetchRange(
    String hostId,
    DateTime from,
    DateTime to,
  ) async => [
    for (final v in _store.map.values)
      if (v.hostId == hostId &&
          !v.arrivedAt.isBefore(from) &&
          v.arrivedAt.isBefore(to))
        v,
  ];

  @override
  Stream<List<Visit>> watchDay(String hostId, DateTime day) {
    final from = DateTime(day.year, day.month, day.day);
    final to = from.add(const Duration(days: 1));
    return _store.watch(
      () =>
          _store.map.values
              .where(
                (v) =>
                    v.hostId == hostId &&
                    !v.arrivedAt.isBefore(from) &&
                    v.arrivedAt.isBefore(to),
              )
              .toList()
            ..sort((a, b) => a.rank.compareTo(b.rank)),
    );
  }

  @override
  Future<Visit> register(Visit visit) async {
    final v = Visit(
      id: visit.id.isEmpty ? _store.newId('v') : visit.id,
      hostId: visit.hostId,
      visitorName: visit.visitorName,
      organisation: visit.organisation,
      categoryId: visit.categoryId,
      purpose: visit.purpose,
      appointmentId: visit.appointmentId,
      arrivedAt: visit.arrivedAt,
      rank: visit.rank,
      registeredBy: visit.registeredBy,
      photo: visit.photo,
      delegation: visit.delegation,
    );
    _store.put(v);
    return v;
  }

  @override
  Future<void> setStatus(String id, VisitStatus status, {DateTime? at}) async {
    final v = _store.map[id];
    if (v != null) _store.put(v.copyWith(status: status, admittedAt: at));
  }

  @override
  Future<void> setRank(String id, double rank) async {
    final v = _store.map[id];
    if (v != null) _store.put(v.copyWith(rank: rank));
  }
}

class FakeNoticeRepository implements NoticeRepository {
  final _store = _Store<Notice>(const [], (n) => n.id);

  @override
  Stream<List<Notice>> watch(Role audience) => _store.watch(
    () =>
        _store.map.values.where((n) => n.audience == audience).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );

  @override
  Future<void> add(Notice notice) async => _store.put(
    Notice(
      id: notice.id.isEmpty ? _store.newId('n') : notice.id,
      kind: notice.kind,
      audience: notice.audience,
      createdAt: notice.createdAt,
      visitorName: notice.visitorName,
      categoryId: notice.categoryId,
      appointmentId: notice.appointmentId,
      from: notice.from,
      to: notice.to,
      note: notice.note,
      link: notice.link,
      urgent: notice.urgent,
    ),
  );

  @override
  Future<void> markRead(String id) async {
    final n = _store.map[id];
    if (n == null) return;
    _store.put(
      Notice(
        id: n.id,
        kind: n.kind,
        audience: n.audience,
        createdAt: n.createdAt,
        visitorName: n.visitorName,
        categoryId: n.categoryId,
        appointmentId: n.appointmentId,
        from: n.from,
        to: n.to,
        read: true,
        note: n.note,
        link: n.link,
        urgent: n.urgent,
      ),
    );
  }
}

class FakeSummonRepository implements SummonRepository {
  FakeSummonRepository({DateTime Function()? clock})
    : _store = _Store<Summon>(
        DemoHistory.of((clock ?? DateTime.now)()).summons,
        (s) => s.id,
      );
  final _Store<Summon> _store;

  @override
  Future<List<Summon>> fetchRange(DateTime from, DateTime to) async => [
    for (final s in _store.map.values)
      if (!s.createdAt.isBefore(from) && s.createdAt.isBefore(to)) s,
  ];

  @override
  Stream<List<Summon>> watchDay(DateTime day) {
    final from = DateTime(day.year, day.month, day.day);
    final to = from.add(const Duration(days: 1));
    return _store.watch(
      () =>
          _store.map.values
              .where(
                (s) => !s.createdAt.isBefore(from) && s.createdAt.isBefore(to),
              )
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  @override
  Future<Summon> send(Summon summon) async {
    final s = summon.copyWith(id: _store.newId('s'));
    _store.put(s);
    return s;
  }

  @override
  Future<void> setStatus(
    String id,
    SummonStatus status, {
    DateTime? at,
    int? etaMinutes,
  }) async {
    final s = _store.map[id];
    if (s != null) {
      _store.put(
        s.copyWith(status: status, respondedAt: at, etaMinutes: etaMinutes),
      );
    }
  }
}

class FakeCallRepository implements CallRepository {
  final _store = _Store<VoiceCall>(const [], (c) => c.id);
  final _candidates = <String, List<Map<String, Object?>>>{};
  final _candidateChanges = StreamController<void>.broadcast();

  @override
  Stream<List<VoiceCall>> watchSince(DateTime from) => _store.watch(
    () =>
        _store.map.values.where((c) => !c.createdAt.isBefore(from)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );

  @override
  Stream<VoiceCall?> watch(String id) => _store.watch(() => _store.map[id]);

  @override
  Future<VoiceCall> start(VoiceCall call) async {
    final c = call.copyWith(id: _store.newId('call'));
    _store.put(c);
    return c;
  }

  @override
  Future<void> answer(String id, Map<String, Object?> sdp, DateTime at) async {
    final c = _store.map[id];
    if (c == null || c.status != CallStatus.ringing) return;
    _store.put(
      c.copyWith(status: CallStatus.accepted, answer: sdp, answeredAt: at),
    );
  }

  @override
  Future<void> setStatus(String id, CallStatus status, {DateTime? at}) async {
    final c = _store.map[id];
    if (c == null || !c.status.isOpen) return;
    _store.put(c.copyWith(status: status, endedAt: at));
  }

  String _key(String id, bool fromCaller) => '$id/${fromCaller ? 'a' : 'b'}';

  @override
  Future<void> addCandidate(
    String id, {
    required bool fromCaller,
    required Map<String, Object?> candidate,
  }) async {
    (_candidates[_key(id, fromCaller)] ??= []).add(candidate);
    _candidateChanges.add(null);
  }

  @override
  Stream<List<Map<String, Object?>>> watchCandidates(
    String id, {
    required bool fromCaller,
  }) async* {
    List<Map<String, Object?>> read() =>
        List.of(_candidates[_key(id, fromCaller)] ?? const []);
    yield read();
    yield* _candidateChanges.stream.map((_) => read());
  }
}
