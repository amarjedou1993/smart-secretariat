import '../models.dart';
import '../repositories.dart';
import 'server_api.dart';
import 'server_reception.dart' show ofOffices;

/// « Mon espace », audience requests, instructions, parapheurs and meetings
/// on the ministry's server.

class ServerPresenceRepository implements PresenceRepository {
  ServerPresenceRepository(this._api);
  final ServerApi _api;

  @override
  Stream<Map<String, Presence>> watchAll() =>
      _api.watch({'presence'}, () async {
        final m = await _api.get('/api/presence') as Map;
        return {
          for (final e in (m['people'] as Map).entries)
            e.key as String: Presence.values.byName(e.value as String),
          // The switch of the head of an office.
          for (final e in (m['offices'] as Map).entries)
            e.key as String: e.value == true ? Presence.office : Presence.away,
        };
      }, empty: const {});

  @override
  Future<void> set(String id, Presence p) async {
    final office = Office.values.asNameMap()[id];
    if (office != null && _api.user?.role == office.principal) {
      await _api.put('/api/presence/offices/$id', {
        'available': p != Presence.away,
      });
    } else {
      await _api.put('/api/presence/mine', {'status': p});
    }
  }
}

class ServerPhotoRequestRepository implements PhotoRequestRepository {
  ServerPhotoRequestRepository(this._api);
  final ServerApi _api;

  static const _path = '/api/photo-requests';

  Stream<List<PhotoRequest>> _watch(String path) => _api.watch(
    {'photoRequests'},
    () async => [
      for (final m in await _api.list(path)) PhotoRequest.fromMap(m),
    ],
    empty: const [],
  );

  @override
  Stream<List<PhotoRequest>> watchAll() => _watch(_path);

  @override
  Stream<PhotoRequest?> watch(String personId) =>
      _watch('$_path/mine').map((l) => l.firstOrNull);

  @override
  Future<void> submit(PhotoRequest r) async {
    await _api.put('$_path/mine', {
      'photo': await _api.stored(r.photo, 'portrait'),
    });
  }

  @override
  Future<void> approve(PhotoRequest r) =>
      _api.post('$_path/${r.personId}/approve');

  @override
  Future<void> reject(String personId) => _api.delete('$_path/$personId');
}

class ServerAudienceRepository implements AudienceRepository, MeetingRequests {
  ServerAudienceRepository(this._api);
  final ServerApi _api;

  static const _path = '/api/audiences';

  static AudienceRequest _request(Object? m) =>
      AudienceRequest.fromMap((m as Map)['id'] as String, m.cast());

  @override
  Stream<List<AudienceRequest>> watchAll() => _api.watch(
    {'audiences'},
    () async =>
        [for (final m in await ofOffices(_api, _path)) _request(m)]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    empty: const [],
  );

  @override
  Stream<List<AudienceRequest>> watchMine(String uid) => _api.watch(
    {'audiences'},
    () async => [for (final m in await _api.list('$_path/mine')) _request(m)],
    empty: const [],
  );

  @override
  Future<AudienceRequest> create(AudienceRequest r) async => _request(
    await _api.post(_path, {
      'hostId': r.hostId,
      'kind': r.kind,
      'subject': r.subject,
      'urgent': r.urgent,
      'minutes': r.minutes,
      'preferred': r.preferred,
      'organIds': r.organIds,
      'attendeeIds': r.attendeeIds,
    }),
  );

  @override
  Future<void> update(AudienceRequest r) async {
    final path = '$_path/${r.id}';
    switch (r.status) {
      case AudienceStatus.declined:
        await _api.post('$path/decline', {'note': r.note});
      case AudienceStatus.proposed:
        await _api.post('$path/propose', {
          'start': r.scheduledStart,
          'note': r.note,
        });
      case AudienceStatus.cancelled:
        await _api.post('$path/cancel');
      case AudienceStatus.pending:
        await _api.post('$path/ask-another', {
          'start': r.preferred.first,
          'note': r.requesterNote,
        });
      case AudienceStatus.accepted:
        await _accept(r, r.scheduledStart!);
    }
  }

  Future<AudienceRequest> _accept(
    AudienceRequest r,
    DateTime start, {
    String? location,
  }) async => _request(
    await _api.post('$_path/${r.id}/accept', {
      'start': start,
      'note': r.note,
      'location': location,
    }),
  );

  /// The person who asked confirms the time proposed; the office accepts.
  @override
  Future<Appointment> schedule(AudienceRequest r, Appointment a) async {
    final mine = r.fromPersonId == _api.user?.personId;
    final done = mine
        ? _request(await _api.post('$_path/${r.id}/confirm'))
        : await _accept(r, a.start, location: a.location);
    return a.copyWith(id: done.appointmentId ?? done.meetingId);
  }

  @override
  Future<Meeting> acceptMeeting(
    AudienceRequest r,
    DateTime start, {
    String? note,
    String? location,
  }) async {
    final done = _request(
      await _api.post('$_path/${r.id}/accept', {
        'start': start,
        'note': note,
        'location': location,
      }),
    );
    final all = await _api.list('/api/meetings', {'hostId': r.hostId});
    return Meeting.fromMap(
      done.meetingId!,
      all.firstWhere((m) => m['id'] == done.meetingId),
    );
  }
}

class ServerInstructionRepository implements InstructionRepository {
  ServerInstructionRepository(this._api);
  final ServerApi _api;

  static const _kind = 'instructions';
  static const _path = '/api/instructions';

  Instruction _keep(Object? m) {
    final k = _api.keep(_kind, m);
    return Instruction.fromMap(k['id'] as String, {
      ...k,
      // A recording without a title.
      'title': k['title'] ?? '🎙',
    });
  }

  @override
  Stream<List<Instruction>> watchAll() => _api.watch(
    {_kind},
    () async =>
        [for (final m in await ofOffices(_api, _path)) _keep(m)]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    empty: const [],
  );

  @override
  Stream<List<Instruction>> watchFor(String personId) => _api.watch(
    {_kind},
    () async => [for (final m in await _api.list('$_path/mine')) _keep(m)],
    empty: const [],
  );

  /// One instruction to several people, sent once.
  @override
  Future<List<Instruction>> send(List<Instruction> l) async {
    if (l.isEmpty) return const [];
    final i = l.first;
    final sent = await _api.post(_path, {
      'hostId': i.hostId,
      'toPersonIds': {for (final x in l) x.toPersonId}.toList(),
      'title': i.title,
      'details': i.details,
      'priority': i.priority,
      'dueAt': i.dueAt,
    });
    return [for (final m in sent as List) _keep(m)];
  }

  @override
  Future<void> update(Instruction i) async {
    final path = '$_path/${i.id}';
    final before = _api.known(_kind, i.id);
    _keep(await switch (i.status) {
      InstructionStatus.validated => _api.post('$path/validate'),
      InstructionStatus.cancelled => _api.post('$path/withdraw'),
      InstructionStatus.inProgress when before?['status'] == 'done' =>
        _api.post('$path/send-back', {'note': i.reviewNote}),
      _ => _api.post('$path/report', {
        'status': i.status,
        'note': i.progressNote == before?['progressNote']
            ? null
            : i.progressNote,
      }),
    });
  }
}

class ServerFolderRepository implements FolderRepository {
  ServerFolderRepository(this._api);
  final ServerApi _api;

  static const _kind = 'folders';
  static const _path = '/api/folders';

  SignFolder _keep(Object? m) {
    final k = _api.keep(_kind, m);
    return SignFolder.fromMap(k['id'] as String, k);
  }

  @override
  Stream<List<SignFolder>> watchAll() => _api.watch({_kind}, () async {
    final l = await ofOffices(_api, _path);
    // The SG follows what went on to the Minister: in both lists.
    return [
      for (final m in {for (final m in l) m['id']: m}.values) _keep(m),
    ]..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
  }, empty: const []);

  @override
  Stream<List<SignFolder>> watchFrom(String directorateId) => _api.watch(
    {_kind},
    () async => [for (final m in await _api.list('$_path/mine')) _keep(m)],
    empty: const [],
  );

  @override
  Future<SignFolder> save(SignFolder f) async {
    final m = _api.known(_kind, f.id);
    if (f.id.isEmpty || m == null) {
      return _keep(await _api.post(_path, await _form(f)));
    }
    final path = '$_path/${f.id}';
    final before = SignFolder.fromMap(f.id, m);
    final step = _step(before, f);
    if (step != null) {
      return _keep(
        await _api.post('$path/$step', {
          if (step == 'return') 'remark': f.remark,
        }),
      );
    }
    return _keep(await _api.put(path, await _form(f)));
  }

  /// What was done to the folder, or null when its details were edited.
  static String? _step(SignFolder before, SignFolder f) {
    if (before.status == FolderStatus.handedBack && f.toHandBack) {
      return 'take-back';
    }
    if (before.visaed != f.visaed && before.hostId != f.hostId) {
      return f.visaed ? 'visa' : 'recall';
    }
    if (before.status != f.status) {
      return switch (f.status) {
        FolderStatus.signed => 'sign',
        FolderStatus.returned => 'return',
        FolderStatus.handedBack => 'hand-back',
        FolderStatus.waiting => 'reopen',
      };
    }
    final edited =
        before.subject != f.subject ||
        before.fromDirectorateId != f.fromDirectorateId ||
        before.priority != f.priority ||
        before.dueAt != f.dueAt ||
        before.photo != f.photo ||
        before.note != f.note;
    if (edited) return null;
    if (f.wantedAt != null && f.wantedAt != before.wantedAt) return 'want';
    if (f.broughtAt != null && f.broughtAt != before.broughtAt) {
      return 'brought';
    }
    return null;
  }

  Future<Json> _form(SignFolder f) async => {
    'hostId': f.hostId,
    'subject': f.subject,
    'fromDirectorateId': f.fromDirectorateId,
    'priority': f.priority,
    'dueAt': f.dueAt,
    'photo': await _api.stored(f.photo, 'folder', f.hostId),
    'note': f.note,
    'version': f.version ?? 0,
  };
}

class ServerMeetingRepository implements MeetingRepository, MeetingDecisions {
  ServerMeetingRepository(this._api);
  final ServerApi _api;

  static const _kind = 'meetings';
  static const _path = '/api/meetings';

  Meeting _keep(Object? m) {
    final k = _api.keep(_kind, m);
    return Meeting.fromMap(k['id'] as String, k);
  }

  @override
  Stream<List<Meeting>> watchAll() => _api.watch(
    {_kind},
    () async =>
        [for (final m in await ofOffices(_api, _path)) _keep(m)]
          ..sort((a, b) => a.start.compareTo(b.start)),
    empty: const [],
  );

  @override
  Stream<List<Meeting>> watchFor(String personId) => _api.watch(
    {_kind},
    () async => [for (final m in await _api.list('$_path/mine')) _keep(m)],
    empty: const [],
  );

  @override
  Future<Meeting> save(Meeting m) async {
    final raw = _api.known(_kind, m.id);
    if (m.id.isEmpty || raw == null) {
      return _keep(await _api.post(_path, _form(m, const {})));
    }
    final path = '$_path/${m.id}';
    final before = Meeting.fromMap(m.id, raw);
    if (m.cancelled && !before.cancelled) {
      return _keep(await _api.post('$path/cancel'));
    }
    if (m.closedAt != null && before.closedAt == null) {
      return _keep(await _api.post('$path/close'));
    }
    final kept = {for (final d in m.decisions) d.id};
    final removed = [
      for (final d in before.decisions)
        if (!kept.contains(d.id)) d.id,
    ];
    // One at a time: an edit made on an older state must not take out what
    // someone else has just added.
    if (removed.length == 1 && m.decisions.length < before.decisions.length) {
      return _keep(await _api.delete('$path/decisions/${removed.single}'));
    }
    return _keep(await _api.put(path, _form(m, raw)));
  }

  static Json _form(Meeting m, Json before) => {
    'hostId': m.hostId,
    'title': m.title,
    'agenda': m.agenda,
    'location': m.location,
    'start': m.start,
    'minutes': m.minutes,
    'inviteeIds': m.inviteeIds,
    'organIds': m.organIds,
    'guests': [for (final g in m.guests) g.toMap()],
    'urgent': before['urgent'] ?? false,
    'speechWanted': before['speechWanted'] ?? false,
    'version': m.version ?? 0,
  };

  @override
  Future<void> addDecision(
    Meeting m, {
    required String text,
    String? personId,
    DateTime? dueAt,
    required bool asInstruction,
  }) async {
    _keep(
      await _api.post('$_path/${m.id}/decisions', {
        'text': text,
        'personId': personId,
        'dueAt': dueAt,
        'asInstruction': asInstruction,
      }),
    );
  }

  @override
  Future<void> respond(String meetingId, MeetingInvitee answer) async {
    _keep(
      await _api.post('$_path/$meetingId/respond', {
        'response': answer.response,
        'delegate': answer.delegate,
      }),
    );
  }
}
