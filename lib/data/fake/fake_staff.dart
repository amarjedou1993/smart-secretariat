import 'dart:async';

import '../models.dart';
import '../repositories.dart';
import 'demo_data.dart';
import 'demo_history.dart';

/// In-memory presence, photo requests and audience requests.

class _Bus {
  final _changes = StreamController<void>.broadcast();
  void ping() => _changes.add(null);
  Stream<R> watch<R>(R Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }
}

class FakePresenceRepository implements PresenceRepository {
  FakePresenceRepository({Map<String, Presence>? initial})
    : _map = {...?initial};
  final Map<String, Presence> _map;
  final _bus = _Bus();

  @override
  Stream<Map<String, Presence>> watchAll() => _bus.watch(() => {..._map});

  @override
  Future<void> set(String personId, Presence presence) async {
    _map[personId] = presence;
    _bus.ping();
  }
}

class FakePhotoRequestRepository implements PhotoRequestRepository {
  FakePhotoRequestRepository(this._directory);
  final DirectoryRepository _directory;
  final _map = <String, PhotoRequest>{};
  final _bus = _Bus();

  @override
  Stream<List<PhotoRequest>> watchAll() => _bus.watch(
    () =>
        _map.values.toList()
          ..sort((a, b) => a.requestedAt.compareTo(b.requestedAt)),
  );

  @override
  Stream<PhotoRequest?> watch(String personId) =>
      _bus.watch(() => _map[personId]);

  @override
  Future<void> submit(PhotoRequest request) async {
    _map[request.personId] = request;
    _bus.ping();
  }

  @override
  Future<void> approve(PhotoRequest request) async {
    final people = await _directory.watchPeople(includeInactive: true).first;
    final p = people.where((p) => p.id == request.personId).firstOrNull;
    if (p != null) {
      await _directory.savePerson(p.copyWith(photoUrl: request.photo));
    }
    _map.remove(request.personId);
    _bus.ping();
  }

  @override
  Future<void> reject(String personId) async {
    _map.remove(personId);
    _bus.ping();
  }
}

class FakeAudienceRepository implements AudienceRepository {
  FakeAudienceRepository(
    this._agenda, {
    DateTime Function()? clock,
    bool demo = true,
  }) : _map = {
         if (demo)
           for (final r in [
             ...DemoData.audiences((clock ?? DateTime.now)()),
             ...DemoHistory.of((clock ?? DateTime.now)()).audiences,
           ])
             r.id: r,
       };
  final AgendaRepository _agenda;
  final Map<String, AudienceRequest> _map;
  final _bus = _Bus();
  int _next = 0;

  List<AudienceRequest> _sorted(bool Function(AudienceRequest) keep) =>
      _map.values.where(keep).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Stream<List<AudienceRequest>> watchAll() =>
      _bus.watch(() => _sorted((_) => true));

  @override
  Stream<List<AudienceRequest>> watchMine(String uid) =>
      _bus.watch(() => _sorted((r) => r.fromUid == uid));

  @override
  Future<AudienceRequest> create(AudienceRequest request) async {
    final r = request.copyWith(id: 'aud-${_next++}');
    _map[r.id] = r;
    _bus.ping();
    return r;
  }

  @override
  Future<void> update(AudienceRequest request) async {
    _map[request.id] = request;
    _bus.ping();
  }

  @override
  Future<Appointment> schedule(
    AudienceRequest request,
    Appointment appointment,
  ) async {
    final a = await _agenda.save(appointment);
    _map[request.id] = request.copyWith(appointmentId: a.id);
    _bus.ping();
    return a;
  }
}

class FakeInstructionRepository implements InstructionRepository {
  FakeInstructionRepository({DateTime Function()? clock, bool demo = true})
    : _map = {
        if (demo)
          for (final i in [
            ...DemoData.instructions((clock ?? DateTime.now)()),
            ...DemoHistory.of((clock ?? DateTime.now)()).instructions,
          ])
            i.id: i,
      };
  final Map<String, Instruction> _map;
  final _bus = _Bus();
  int _next = 0;

  List<Instruction> _sorted(bool Function(Instruction) keep) =>
      _map.values.where(keep).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Stream<List<Instruction>> watchAll() =>
      _bus.watch(() => _sorted((_) => true));

  @override
  Stream<List<Instruction>> watchFor(String personId) =>
      _bus.watch(() => _sorted((i) => i.toPersonId == personId));

  @override
  Future<List<Instruction>> send(List<Instruction> instructions) async {
    final out = [
      for (final i in instructions) i.copyWith(id: 'ins-${_next++}'),
    ];
    for (final i in out) {
      _map[i.id] = i;
    }
    _bus.ping();
    return out;
  }

  @override
  Future<void> update(Instruction instruction) async {
    _map[instruction.id] = instruction;
    _bus.ping();
  }
}

class FakeFolderRepository implements FolderRepository {
  FakeFolderRepository({DateTime Function()? clock, bool demo = true})
    : _map = {
        if (demo)
          for (final f in [
            ...DemoData.folders((clock ?? DateTime.now)()),
            ...DemoHistory.of((clock ?? DateTime.now)()).folders,
          ])
            f.id: f,
      };
  final Map<String, SignFolder> _map;
  final _bus = _Bus();
  int _next = 0;

  List<SignFolder> _sorted(bool Function(SignFolder) keep) =>
      _map.values.where(keep).toList()
        ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

  @override
  Stream<List<SignFolder>> watchAll() => _bus.watch(() => _sorted((_) => true));

  @override
  Stream<List<SignFolder>> watchFrom(String directorateId) =>
      _bus.watch(() => _sorted((f) => f.fromDirectorateId == directorateId));

  @override
  Future<SignFolder> save(SignFolder folder) async {
    final f = folder.id.isEmpty
        ? folder.copyWith(id: 'fol-${_next++}')
        : folder;
    _map[f.id] = f;
    _bus.ping();
    return f;
  }
}

class FakeMeetingRepository implements MeetingRepository {
  FakeMeetingRepository({DateTime Function()? clock, bool demo = true})
    : _map = {
        if (demo)
          for (final m in DemoData.meetings((clock ?? DateTime.now)())) m.id: m,
      };
  final Map<String, Meeting> _map;
  final _bus = _Bus();
  int _next = 0;

  List<Meeting> _sorted(bool Function(Meeting) keep) =>
      _map.values.where(keep).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  @override
  Stream<List<Meeting>> watchAll() => _bus.watch(() => _sorted((_) => true));

  @override
  Stream<List<Meeting>> watchFor(String personId) =>
      _bus.watch(() => _sorted((m) => m.inviteeIds.contains(personId)));

  @override
  Future<Meeting> save(Meeting meeting) async {
    final m = meeting.id.isEmpty
        ? meeting.copyWith(id: 'meet-${_next++}')
        : meeting;
    _map[m.id] = m;
    _bus.ping();
    return m;
  }

  @override
  Future<void> respond(String meetingId, MeetingInvitee answer) async {
    final m = _map[meetingId];
    if (m == null) return;
    _map[meetingId] = m.copyWith(
      invitees: [
        for (final i in m.invitees) i.personId == answer.personId ? answer : i,
      ],
    );
    _bus.ping();
  }
}

class FakeAuditRepository implements AuditRepository {
  FakeAuditRepository({DateTime Function()? clock, bool demo = true})
    : _list = [if (demo) ...DemoData.audit((clock ?? DateTime.now)())];
  final List<AuditEntry> _list;
  final _bus = _Bus();
  int _next = 0;

  @override
  Stream<List<AuditEntry>> watchRecent({int limit = 500}) => _bus.watch(
    () =>
        ([..._list]..sort((a, b) => b.at.compareTo(a.at))).take(limit).toList(),
  );

  @override
  Future<void> add(AuditEntry entry) async {
    _list.add(
      AuditEntry(
        id: 'audit-${_next++}',
        at: entry.at,
        action: entry.action,
        actorUid: entry.actorUid,
        actorName: entry.actorName,
        target: entry.target,
        detail: entry.detail,
      ),
    );
    _bus.ping();
  }
}

class FakeDeviceRepository implements DeviceRepository {
  FakeDeviceRepository({DateTime Function()? clock, bool demo = true})
    : _map = {
        if (demo)
          for (final d in DemoData.devices((clock ?? DateTime.now)())) d.uid: d,
      };
  final Map<String, DeviceStatus> _map;
  final _bus = _Bus();

  @override
  Stream<List<DeviceStatus>> watchAll() => _bus.watch(
    () => _map.values.toList()..sort((a, b) => a.name.compareTo(b.name)),
  );

  @override
  Future<void> report(DeviceStatus status) async {
    _map[status.uid] = status;
    _bus.ping();
  }
}

class FakeSettingsRepository implements SettingsRepository {
  AppSettings _settings = const AppSettings();
  final _bus = _Bus();

  @override
  Stream<AppSettings> watch() => _bus.watch(() => _settings);

  @override
  Future<void> save(AppSettings settings) async {
    _settings = settings;
    _bus.ping();
  }

  @override
  Stream<DateTime?> watchBackup() {
    final now = DateTime.now();
    return Stream.value(DateTime(now.year, now.month, now.day, 2));
  }
}

class FakeOrganRepository implements OrganRepository {
  FakeOrganRepository({bool demo = true})
    : _map = {
        if (demo)
          for (final o in DemoData.organs) o.id: o,
      };
  final Map<String, Organ> _map;
  final _bus = _Bus();
  int _next = 0;

  @override
  Stream<List<Organ>> watchAll() => _bus.watch(
    () => _map.values.toList()..sort((a, b) => a.nameFr.compareTo(b.nameFr)),
  );

  @override
  Future<Organ> save(Organ organ) async {
    final o = organ.id.isEmpty
        ? Organ(
            id: 'org-${_next++}',
            nameFr: organ.nameFr,
            nameAr: organ.nameAr,
            shortName: organ.shortName,
            headName: organ.headName,
            headTitle: organ.headTitle,
            phone: organ.phone,
            contacts: organ.contacts,
            active: organ.active,
          )
        : organ;
    _map[o.id] = o;
    _bus.ping();
    return o;
  }
}
