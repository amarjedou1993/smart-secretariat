import 'dart:async';

import '../models.dart';
import '../repositories.dart';
import 'server_api.dart';

/// The agenda, the waiting room, the bell, summons and calls on the
/// ministry's server. The screens hand over whole records; what changed in
/// them becomes the matching command.

bool _late(Object e) =>
    e is ServerFailure && (e.code == 'wrong-state' || e.code == 'not-found');

/// The list two offices share is read once for each.
Future<List<Json>> ofOffices(
  ServerApi api,
  String path, [
  Map<String, Object?> query = const {},
]) async {
  final lists = await Future.wait([
    for (final o in api.offices) api.list(path, {'hostId': o.hostId, ...query}),
  ]);
  return [for (final l in lists) ...l];
}

Appointment _appointment(Json m) => Appointment.fromMap(m['id'] as String, {
  ...m,
  // Missions and ceremonies are not visits.
  'categoryId': m['categoryId'] ?? '',
});

class ServerAgendaRepository implements AgendaRepository, SeriesAgenda {
  ServerAgendaRepository(this._api);
  final ServerApi _api;

  static const _kind = 'appointments';
  static const _path = '/api/appointments';
  static const _andLater = {'scope': 'later'};

  Appointment _keep(Object? m) => _appointment(_api.keep(_kind, m));

  @override
  Stream<List<Appointment>> watchRange(
    String hostId,
    DateTime from,
    DateTime to,
  ) {
    if (_api.user?.role == Role.wallScreen) return _onWall(hostId, from, to);
    return _api.watch({_kind}, () async {
      final l = await _api.list(_path, {
        'hostId': hostId,
        'from': from,
        'to': to,
      });
      return [for (final m in l) _keep(m)];
    }, empty: const []);
  }

  Stream<List<Appointment>> _onWall(
    String hostId,
    DateTime from,
    DateTime to,
  ) => _api.watch({'wall'}, () async {
    final board = await _api.get('/api/wall') as Map;
    return [
      for (final m in (board['programme'] as List).cast<Json>())
        if (m['hostId'] == hostId)
          Appointment.fromMap(m['id'] as String, {
            ...m,
            'categoryId': '',
            'onWall': true,
          }),
    ];
  }, empty: const []);

  Json _form(Appointment a) {
    final before = _api.known(_kind, a.id);
    return {
      'hostId': a.hostId,
      'visitorName': a.visitorName,
      'organisation': a.organisation,
      'categoryId': a.kind.isVisit ? a.categoryId : null,
      'categoryDetail': a.categoryDetail,
      'kind': a.kind,
      'urgent': a.urgent,
      'subject': a.subject,
      'location': a.location,
      'start': a.start,
      'minutes': a.minutes,
      'notes': a.notes,
      'speechWanted': a.speechWanted,
      'onWall': a.onWall,
      'version': a.version ?? before?['version'] ?? 0,
    };
  }

  @override
  Future<Appointment> save(Appointment a) async => _keep(
    a.id.isEmpty
        ? await _api.post(_path, _form(a))
        : await _api.put('$_path/${a.id}', _form(a)),
  );

  @override
  Future<Appointment> saveSeries(
    Appointment first,
    List<DateTime> starts,
  ) async {
    final all = await _api.post('$_path/series', {
      'appointment': _form(first),
      'starts': [for (final s in starts) s.toUtc().toIso8601String()],
    });
    return [for (final m in all as List) _keep(m)].first;
  }

  @override
  Future<void> saveLater(Appointment a) async {
    _keep(await _api.put('$_path/${a.id}', _form(a), _andLater));
  }

  @override
  Future<List<Appointment>> cancelLater(Appointment a) async => [
    for (final m
        in await _api.post('$_path/${a.id}/cancel', {}, _andLater) as List)
      _keep(m),
  ];

  @override
  Future<void> setStatus(String id, AppointmentStatus status) async {
    final path = '$_path/$id';
    switch (status) {
      case AppointmentStatus.cancelled:
        for (final m in await _api.post('$path/cancel') as List) {
          _keep(m);
        }
      case AppointmentStatus.scheduled:
        _keep(await _api.post('$path/restore'));
      case AppointmentStatus.done:
        try {
          _keep(await _api.post('$path/done'));
        } on ServerFailure catch (e) {
          // Ending the visit already did it (and the reception, which may
          // end a visit, does not see the agenda).
          if (!_late(e)) rethrow;
        }
    }
  }

  @override
  Future<void> reschedule(Appointment a, DateTime newStart) async {
    _keep(
      await _api.post('$_path/${a.id}/reschedule', {
        'start': newStart,
        'version': _api.known(_kind, a.id)?['version'] ?? a.version ?? 0,
      }),
    );
  }
}

class ServerVisitRepository implements VisitRepository {
  ServerVisitRepository(this._api);
  final ServerApi _api;

  static const _kind = 'visits';
  static const _path = '/api/visits';

  Visit _keep(Object? m) {
    final k = _api.keep(_kind, m);
    return Visit.fromMap(k['id'] as String, k);
  }

  @override
  Future<List<Visit>> fetchRange(
    String hostId,
    DateTime from,
    DateTime to,
  ) async => [
    for (final m in await _api.list(_path, {
      'hostId': hostId,
      'from': from,
      'to': to,
    }))
      _keep(m),
  ];

  @override
  Stream<List<Visit>> watchDay(String hostId, DateTime day) {
    if (_api.user?.role == Role.wallScreen) return _onWall(hostId, day);
    final from = DateTime(day.year, day.month, day.day);
    return _api.watch(
      {_kind},
      () => fetchRange(
        hostId,
        from,
        DateTime(from.year, from.month, from.day + 1),
      ),
      empty: const [],
    );
  }

  /// The lobby's TV receives numbers, never names.
  Stream<List<Visit>> _onWall(String hostId, DateTime day) =>
      _api.watch({'wall'}, () async {
        final board = await _api.get('/api/wall') as Map;
        return [
          for (final m in (board['visits'] as List).cast<Json>())
            if (m['hostId'] == hostId)
              Visit.fromMap(m['id'] as String, {
                ...m,
                'visitorName': '',
                'categoryId': '',
                'arrivedAt': m['admittedAt'] ?? day,
              }),
        ];
      }, empty: const []);

  /// The server gives the number, the time and the place in the queue.
  @override
  Future<Visit> register(Visit v) async => _keep(
    await _api.post(_path, {
      'hostId': v.hostId,
      'visitorName': v.visitorName,
      'organisation': v.organisation,
      'categoryId': v.categoryId,
      'categoryDetail': v.categoryDetail,
      'urgent': v.urgent,
      'purpose': v.purpose,
      'appointmentId': v.appointmentId,
      'photo': await _api.stored(v.photo, 'visit', v.hostId),
      'delegation': [for (final d in v.delegation) d.toMap()],
    }),
  );

  @override
  Future<void> setStatus(String id, VisitStatus status, {DateTime? at}) async {
    _keep(
      await _api.post(
        '$_path/$id/${switch (status) {
          VisitStatus.withHost => 'admit',
          VisitStatus.done => 'finish',
          VisitStatus.left => 'leave',
          VisitStatus.waiting => throw ArgumentError.value(status),
        }}',
      ),
    );
  }

  /// [rank] falls between two visitors of the queue as last read: the
  /// server is told in front of whom.
  @override
  Future<void> setRank(String id, double rank) async {
    final moved = _api.known(_kind, id);
    final behind = [
      for (final m in _api.allKnown(_kind))
        if (m['id'] != id &&
            m['hostId'] == moved?['hostId'] &&
            m['day'] == moved?['day'] &&
            m['status'] == 'waiting' &&
            (m['rank'] as num) > rank)
          m,
    ]..sort((a, b) => (a['rank'] as num).compareTo(b['rank'] as num));
    final queue = await _api.post('$_path/$id/place', {
      'beforeId': behind.firstOrNull?['id'],
    });
    for (final m in queue as List) {
      _keep(m);
    }
  }
}

class ServerNoticeRepository implements NoticeRepository {
  ServerNoticeRepository(this._api);
  final ServerApi _api;

  @override
  Stream<List<Notice>> watch(
    Role audience,
  ) => _api.watch({'notices'}, () async {
    final kinds = NoticeKind.values.asNameMap();
    // The people entrusted with speeches have notices of their own.
    final personal = audience.onlyMySpace;
    return [
      for (final m in await _api.list(
        personal ? '/api/notices/personal' : '/api/notices',
        {if (!personal) 'hostId': (audience.office ?? Office.minister).hostId},
      ))
        if (kinds.containsKey(m['kind']))
          Notice.fromMap(m['id'] as String, {
            ...m,
            'audience': m['audience'] ?? audience.name,
          }),
    ];
  }, empty: const []);

  /// The server writes the notices of what it changes; only the words of
  /// the Minister or the SG to their secretariat come from here.
  @override
  Future<void> add(Notice n) async {
    if (n.kind != NoticeKind.delegated) return;
    await _api.post('/api/notices/delegate', {
      'title': n.visitorName,
      'link': n.link,
      'note': n.note,
    });
  }

  @override
  Future<void> markRead(String id) async {
    try {
      await _api.post('/api/notices/$id/read');
    } on ServerFailure catch (e) {
      // Someone else's bell (super-admin, reception): it stays unread.
      if (!_late(e)) rethrow;
    }
  }
}

class ServerSummonRepository implements SummonRepository {
  ServerSummonRepository(this._api);
  final ServerApi _api;

  static const _path = '/api/summons';

  Summon _summon(Json m) => Summon.fromMap(m['id'] as String, {
    ...m,
    // « Faire venir » rings at the secretariat itself, whoever is there.
    'toPersonId':
        m['toPersonId'] ??
        (_api.user?.role.office?.hostId == m['hostId'] &&
                (_api.user?.role.isDesk ?? false)
            ? _api.user!.personId
            // Never someone else's: an account without a person has ''.
            : 'desk-${m['hostId']}'),
  });

  @override
  Future<List<Summon>> fetchRange(DateTime from, DateTime to) async =>
      _newestFirst(await ofOffices(_api, _path, {'from': from, 'to': to}));

  List<Summon> _newestFirst(Iterable<Json> l) => [
    for (final m in {for (final m in l) m['id']: m}.values) _summon(m),
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Those the office sent and those the person received.
  @override
  Stream<List<Summon>> watchDay(DateTime day) =>
      _api.watch({'summons'}, () async {
        final from = DateTime(day.year, day.month, day.day);
        final to = DateTime(day.year, day.month, day.day + 1);
        final lists = await Future.wait([
          if (_api.user?.role != Role.reception)
            ofOffices(_api, _path, {'from': from, 'to': to}),
          _api.list('$_path/mine'),
        ]);
        return _newestFirst([for (final l in lists) ...l]);
      }, empty: const []);

  @override
  Future<Summon> send(Summon s) async => _summon(
    // Without a person, « Faire venir » rings at the office's secretariat.
    (await (s.toDesk
                ? _api.post('$_path/call')
                : _api.post(_path, {
                    'hostId': s.hostId,
                    'toPersonId': s.toPersonId,
                    'urgency': s.urgency,
                    'note': s.note,
                  }))
            as Map)
        .cast(),
  );

  @override
  Future<void> setStatus(
    String id,
    SummonStatus status, {
    DateTime? at,
    int? etaMinutes,
  }) async {
    switch (status) {
      case SummonStatus.arrived:
        await _api.post('$_path/$id/arrived');
      case SummonStatus.cancelled:
        await _api.post('$_path/$id/withdraw');
      default:
        await _api.post('$_path/$id/reply', {
          'status': status,
          'etaMinutes': etaMinutes,
        });
    }
  }
}

/// The signalling of voice calls; the voice goes straight between the two
/// devices, on the ministry's own network.
class ServerCallRepository implements CallRepository {
  ServerCallRepository(this._api);
  final ServerApi _api;

  static const _path = '/api/calls';

  static VoiceCall _call(Object? m) =>
      VoiceCall.fromMap((m as Map)['id'] as String, m.cast());

  @override
  Stream<List<VoiceCall>> watchSince(DateTime from) => _api.watch(
    {'calls'},
    () async => [
      for (final m in await _api.list(_path))
        if (_call(m) case final c when !c.createdAt.isBefore(from)) c,
    ],
    empty: const [],
  );

  @override
  Stream<VoiceCall?> watch(String id) => _api.watch<VoiceCall?>(
    {'calls'},
    () async => _call(await _api.get('$_path/$id')),
    empty: null,
    when: (e) => e.id == id,
  );

  static Json _sdp(Map<String, Object?>? m) => {
    'type': m?['type'],
    'sdp': m?['sdp'],
  };

  @override
  Future<VoiceCall> start(VoiceCall c) async => _call(
    await _api.post(_path, {'toLine': c.toLine, 'offer': _sdp(c.offer)}),
  );

  @override
  Future<void> answer(String id, Map<String, Object?> sdp, DateTime at) =>
      _api.post('$_path/$id/answer', _sdp(sdp));

  /// Hanging up always works on this device, also when the other side was
  /// faster or the network is gone.
  @override
  Future<void> setStatus(String id, CallStatus status, {DateTime? at}) async {
    try {
      await _api
          .post('$_path/$id/status', {'status': status})
          .timeout(const Duration(seconds: 3));
    } on ServerFailure {
      return;
    } on TimeoutException {
      return;
    }
  }

  @override
  Future<void> addCandidate(
    String id, {
    required bool fromCaller,
    required Map<String, Object?> candidate,
  }) async {
    try {
      await _api.post('$_path/$id/candidates', {
        'candidate': candidate['candidate'],
        'sdpMid': candidate['sdpMid'],
        'sdpMLineIndex': candidate['sdpMLineIndex'],
      });
    } on ServerFailure catch (e) {
      // The call ended meanwhile.
      if (!_late(e)) rethrow;
    }
  }

  @override
  Stream<List<Map<String, Object?>>> watchCandidates(
    String id, {
    required bool fromCaller,
  }) {
    final all = <Json>[];
    Object? after = 0;
    return _api.watch(
      {'calls'},
      () async {
        for (final r in await _api.list('$_path/$id/candidates', {
          'after': after,
        })) {
          after = r['seq'];
          all.add((r['candidate'] as Map).cast());
        }
        return [...all];
      },
      empty: const [],
      when: (e) => e.id == id,
    );
  }
}
