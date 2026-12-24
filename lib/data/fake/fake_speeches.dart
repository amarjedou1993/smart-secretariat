import 'dart:async';
import 'dart:typed_data';

import '../models.dart';
import '../repositories.dart';
import '../shared_calendar.dart';
import 'demo_speeches.dart';

/// In-memory files, speeches, permissions and sounds.

class _Bus {
  final _changes = StreamController<void>.broadcast();
  void ping() => _changes.add(null);
  Stream<R> watch<R>(R Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }
}

class FakeFileRepository implements FileRepository {
  final _map = <String, Uint8List>{};
  int _next = 0;

  @override
  int get maxBytes => 20 * 1024 * 1024;

  String _put(Uint8List b) {
    final id = 'memory:${_next++}';
    _map[id] = b;
    return id;
  }

  @override
  Future<String> storeSpeech(Uint8List pdf, String hostId) async => _put(pdf);

  @override
  Future<String> storeVoice(
    Uint8List sound,
    String mime,
    String hostId,
  ) async => _put(sound);

  @override
  Future<Uint8List> read(String address) async =>
      _map[address] ??
      (address.startsWith('demo:voice')
          ? DemoSpeeches.voice()
          : await DemoSpeeches.pdf(address));
}

class FakeSpeechRepository implements SpeechRepository {
  FakeSpeechRepository({DateTime Function()? clock, bool demo = true})
    : _map = {
        if (demo)
          for (final s in DemoSpeeches.speeches((clock ?? DateTime.now)()))
            s.id: s,
      };
  final Map<String, Speech> _map;
  final _bus = _Bus();
  int _next = 0;

  @override
  Stream<List<Speech>> watch(String hostId) => _bus.watch(
    () => [
      for (final s in _map.values)
        if (s.hostId == hostId) s,
    ]..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt)),
  );

  @override
  Future<Speech> add(Speech s) async {
    final numbers = [
      0,
      for (final o in _map.values)
        if (o.eventId == s.eventId) o.number,
    ]..sort();
    final saved = Speech.fromMap('sp-${_next++}', {
      ...s.toMap(),
      'number': numbers.last + 1,
    });
    _map[saved.id] = saved;
    _bus.ping();
    return saved;
  }

  @override
  Future<void> remove(Speech s) async {
    _map.remove(s.id);
    _bus.ping();
  }
}

class FakeSharedCalendarRepository implements SharedCalendarRepository {
  FakeSharedCalendarRepository(
    this._agenda,
    this._meetings,
    this._speeches,
    this._uid,
  );
  final AgendaRepository _agenda;
  final MeetingRepository _meetings;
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
    _meetings.watchAll(),
    _speeches.watch(hostId),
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

class FakeGrantRepository implements GrantRepository {
  final _map = <String, Set<Grant>>{
    // The communication adviser writes; a chargée de mission does protocol.
    'p-be': {const Grant(Permission.speeches, Office.minister)},
    'p-km': {const Grant(Permission.protocol, Office.minister)},
  };
  final _bus = _Bus();

  @override
  Stream<Map<String, Set<Grant>>> watchAll() => _bus.watch(() => {..._map});

  @override
  Stream<Set<Grant>> watchMine(String personId) =>
      _bus.watch(() => {...?_map[personId]});

  @override
  Future<void> save(String personId, Set<Grant> grants) async {
    _map[personId] = {...grants};
    _bus.ping();
  }
}

class FakePreferenceRepository implements PreferenceRepository {
  final _map = <String, Map<AlertType, String>>{};
  final _bus = _Bus();

  @override
  Stream<Map<AlertType, String>> watchSounds(String uid) =>
      _bus.watch(() => {...?_map[uid]});

  @override
  Future<void> saveSounds(String uid, Map<AlertType, String> sounds) async {
    _map[uid] = {...sounds};
    _bus.ping();
  }

  final _cleared = <String, Map<String, int>>{};

  @override
  Stream<Map<String, int>> watchCleared(String uid) =>
      _bus.watch(() => {...?_cleared[uid]});

  @override
  Future<void> clear(String uid, Map<String, int> items) async {
    _cleared[uid] = {...?_cleared[uid], ...items};
    _bus.ping();
  }
}
