import 'dart:typed_data';

import '../models.dart';
import '../repositories.dart';
import 'server_api.dart';

/// Speeches, voice notes, permissions and sounds on the ministry's server.

class ServerFileRepository implements FileRepository {
  ServerFileRepository(this._api);
  final ServerApi _api;

  @override
  int get maxBytes => 20 * 1024 * 1024;

  @override
  Future<String> storeSpeech(Uint8List pdf, String hostId) =>
      _api.upload(pdf, 'speech', mime: 'application/pdf', hostId: hostId);

  @override
  Future<String> storeVoice(Uint8List sound, String mime, String hostId) =>
      _api.upload(sound, 'voice', mime: mime, hostId: hostId);

  @override
  Future<Uint8List> read(String address) => _api.file(address);
}

class ServerSpeechRepository implements SpeechRepository {
  ServerSpeechRepository(this._api);
  final ServerApi _api;

  static const _path = '/api/speeches';

  static Speech _speech(Object? m) =>
      Speech.fromMap((m as Map)['id'] as String, m.cast());

  @override
  Stream<List<Speech>> watch(String hostId) => _api.watch(
    {'speeches'},
    () async => [
      for (final m in await _api.list(_path, {'hostId': hostId})) _speech(m),
    ],
    empty: const [],
  );

  @override
  Future<Speech> add(Speech s) async => _speech(
    await _api.post(_path, {
      'appointmentId': s.appointmentId,
      'meetingId': s.meetingId,
      'file': s.file,
      'name': s.name,
      'urgent': s.urgent,
    }),
  );

  @override
  Future<void> remove(Speech s) => _api.delete('$_path/${s.id}');
}

class ServerSharedCalendarRepository implements SharedCalendarRepository {
  ServerSharedCalendarRepository(this._api);
  final ServerApi _api;

  @override
  Stream<List<SharedEvent>> watch(
    String hostId,
    DateTime from,
    DateTime to, {
    required Set<Grant> grants,
  }) => _api.watch(
    {'calendar', 'appointments', 'meetings', 'speeches', 'grants'},
    () async => [
      for (final m in await _api.list('/api/calendar', {
        'hostId': hostId,
        'from': from,
        'to': to,
      }))
        SharedEvent.fromMap(hostId, m),
    ],
    empty: const [],
  );
}

class ServerGrantRepository implements GrantRepository {
  ServerGrantRepository(this._api);
  final ServerApi _api;

  static Grant? _grant(Map<Object?, Object?> m) =>
      Grant.parse('${m['permission']}:${m['hostId']}');

  @override
  Stream<Map<String, Set<Grant>>> watchAll() =>
      _api.watch({'grants'}, () async {
        final out = <String, Set<Grant>>{};
        for (final m in await _api.list('/api/grants')) {
          if (_grant(m) case final g?) {
            (out[m['personId'] as String] ??= {}).add(g);
          }
        }
        return out;
      }, empty: const {});

  @override
  Stream<Set<Grant>> watchMine(String personId) => _api.watch(
    {'grants'},
    () async {
      final me = await _api.get('/api/auth/me') as Map;
      return {
        for (final m in (me['grants'] as List?) ?? const []) ?_grant(m as Map),
      };
    },
    empty: const {},
  );

  @override
  Future<void> save(String personId, Set<Grant> grants) =>
      _api.put('/api/grants/$personId', {
        'grants': [
          for (final g in grants)
            {'permission': g.permission.name, 'hostId': g.office.name},
        ],
      });
}

class ServerPreferenceRepository implements PreferenceRepository {
  ServerPreferenceRepository(this._api);
  final ServerApi _api;

  static const _path = '/api/preferences';

  @override
  Stream<Map<AlertType, String>> watchSounds(String uid) => _api.watch(
    {'preferences'},
    () async => soundsFrom((await _api.get(_path) as Map)['sounds']),
    empty: const {},
  );

  @override
  Future<void> saveSounds(String uid, Map<AlertType, String> sounds) =>
      _api.put(_path, {
        'sounds': {for (final e in sounds.entries) e.key.name: e.value},
      });

  @override
  Stream<Map<String, int>> watchCleared(String uid) => _api.watch(
    {'preferences'},
    () async => clearedFrom((await _api.get('$_path/cleared') as Map)['items']),
    empty: const {},
  );

  @override
  Future<void> clear(String uid, Map<String, int> items) =>
      _api.put('$_path/cleared', {'items': items});
}
