import '../models.dart';
import '../repositories.dart';
import 'server_api.dart';

/// The directory, accounts, devices, audit log and settings on the
/// ministry's server.

class ServerDirectoryRepository implements DirectoryRepository {
  ServerDirectoryRepository(this._api);
  final ServerApi _api;

  static const _kind = 'people';
  static const _path = '/api/people';

  Person _keep(Object? m) {
    final k = _api.keep(_kind, m);
    return Person.fromMap(k['id'] as String, k);
  }

  @override
  Stream<List<Person>> watchPeople({bool includeInactive = false}) {
    if (_api.user?.role == Role.wallScreen) return _heads();
    return _api.watch({_kind, 'staffCategories'}, () async {
      final lists = await Future.wait([
        _api.list('/api/staff-categories'),
        _api.list(_path, {if (includeInactive) 'includeInactive': true}),
      ]);
      final order = {
        for (final c in lists[0]) c['id']: (c['order'] as num).toInt(),
      };
      int rank(Person p) => order[p.categoryId] ?? 99;
      return [for (final m in lists[1]) _keep(m)]..sort((a, b) {
        final c = rank(a).compareTo(rank(b));
        return c != 0 ? c : a.fullName.compareTo(b.fullName);
      });
    }, empty: const []);
  }

  /// All the lobby's TV may know of the directory.
  Stream<List<Person>> _heads() => _api.watch({_kind, 'wall'}, () async {
    final board = await _api.get('/api/wall') as Map;
    return [
      for (final m in (board['heads'] as List).cast<Json>())
        Person.fromMap(m['hostId'] as String, {
          ...m,
          'categoryId': '',
          'role': Office.fromHost(m['hostId'] as String).principal.name,
        }),
    ];
  }, empty: const []);

  @override
  Stream<List<StaffCategory>> watchCategories() => _api.watch(
    {'staffCategories'},
    () async => [
      for (final m in await _api.list('/api/staff-categories'))
        StaffCategory.fromMap(m['id'] as String, m),
    ],
    empty: const [],
  );

  @override
  Stream<List<Directorate>> watchDirectorates() => _api.watch(
    {'directorates'},
    () async => [
      for (final m in await _api.list('/api/directorates'))
        Directorate.fromMap(m['id'] as String, m),
    ],
    empty: const [],
  );

  @override
  Future<void> savePerson(Person p) async {
    final before = _api.known(_kind, p.id);
    final form = {
      'fullName': p.fullName,
      'titleFr': p.titleFr,
      'titleAr': p.titleAr,
      'categoryId': p.categoryId,
      'role': p.role,
      'directorateId': p.directorateId,
      'postId': p.postId,
      'attachedTo': p.attachedTo ?? before?['attachedTo'],
      'photoUrl': await _api.stored(p.photoUrl, 'portrait'),
      'office': p.office,
      'extension': p.extension,
      'canBeSummoned': p.canBeSummoned,
      'version': p.version ?? before?['version'] ?? 0,
    };
    _keep(
      before == null
          ? await _api.post(_path, form)
          : await _api.put('$_path/${p.id}', form),
    );
  }

  @override
  Future<void> setActive(String personId, bool active) async {
    _keep(await _api.put('$_path/$personId/active', {'active': active}));
  }

  @override
  Future<void> saveCategory(StaffCategory c) =>
      _api.put('/api/staff-categories/${c.id}', c.toMap());

  @override
  Future<void> deleteCategory(String id) =>
      _api.delete('/api/staff-categories/$id');
}

class ServerVisitorCategoryRepository implements VisitorCategoryRepository {
  ServerVisitorCategoryRepository(this._api);
  final ServerApi _api;

  static const _path = '/api/visitor-categories';

  @override
  Stream<List<VisitorCategory>> watchAll() => _api.watch(
    {'visitorCategories'},
    () async => [
      for (final m in await _api.list(_path))
        VisitorCategory.fromMap(m['id'] as String, m),
    ],
    empty: const [],
  );

  @override
  Future<void> save(VisitorCategory c) =>
      _api.put('$_path/${c.id}', {...c.toMap(), 'needsDetail': c.needsDetail});

  @override
  Future<void> delete(String id) => _api.delete('$_path/$id');
}

class ServerAccountRepository implements AccountRepository, AccountKeys {
  ServerAccountRepository(this._api);
  final ServerApi _api;

  static const _path = '/api/accounts';

  /// The server says a code once, when it makes it. It stays on this screen
  /// until it is used or replaced.
  final _codes = <String, (String code, DateTime? expires)>{};

  static DateTime? _expires(Map<Object?, Object?> m) =>
      DateTime.tryParse('${m['enrolmentCodeExpiresAt']}');

  Account _account(Object? json) {
    final m = json as Map;
    final uid = m['uid'] as String;
    if (m['enrolmentCode'] case final String code) {
      _codes[uid] = (code, _expires(m));
    }
    final code = _codes[uid];
    final expires = _expires(m);
    final waiting =
        code != null &&
        expires != null &&
        code.$2?.difference(expires).inSeconds == 0;
    return Account(
      uid: uid,
      displayName: m['displayName'] as String,
      initials: (m['initials'] as String?) ?? '',
      role: Role.values.byName(m['role'] as String),
      kind: AccountKind.values.byName(m['kind'] as String),
      personId: m['personId'] as String?,
      email: m['email'] as String?,
      enrolmentCode: waiting ? code.$1 : null,
    );
  }

  @override
  Stream<List<Account>> watchAll() => _api.watch(
    {'accounts'},
    () async => [for (final m in await _api.list(_path)) _account(m)],
    empty: const [],
  );

  Future<Account> _create(String path, Json body) async {
    try {
      return _account(await _api.post(path, body));
    } on ServerFailure catch (e) {
      throw AuthFailure(e.status == 0 ? 'network' : e.code);
    }
  }

  @override
  Future<Account> createDeviceAccount({
    required Person person,
    required Role role,
    required String pin,
  }) {
    // The lobby's TV belongs to nobody.
    final nobody = role == Role.wallScreen || person.categoryId.isEmpty;
    return _create('$_path/device', {
      'personId': nobody ? null : person.id,
      'displayName': nobody ? person.fullName : null,
      'role': role,
      'pin': pin,
    });
  }

  @override
  Future<Account> createDashboardAccount({
    required String displayName,
    required Role role,
    required String email,
    required String password,
    String? personId,
  }) => _create('$_path/dashboard', {
    'displayName': displayName,
    'role': role,
    'email': email.trim(),
    'password': password,
    'personId': personId,
  });

  @override
  Future<Account> newEnrolmentCode(String uid) =>
      _create('$_path/$uid/enrolment-code', const {});

  @override
  Future<void> resetSecret(String uid, String secret) async {
    try {
      await _api.put('$_path/$uid/secret', {'secret': secret});
    } on ServerFailure catch (e) {
      throw AuthFailure(e.status == 0 ? 'network' : e.code);
    }
  }

  @override
  Future<void> setRole(String uid, Role role) =>
      _api.put('$_path/$uid/role', {'role': role});

  @override
  Future<void> revoke(String uid) => _api.delete('$_path/$uid');
}

/// The server writes the log itself; the app only reads it.
class ServerAuditRepository implements AuditRepository {
  ServerAuditRepository(this._api);
  final ServerApi _api;

  @override
  Stream<List<AuditEntry>> watchRecent({int limit = 500}) => _api.watch(
    const {},
    () async => [
      for (final m in await _api.list('/api/audit', {'limit': limit}))
        AuditEntry.fromMap('${m['id']}', m),
    ],
    empty: const [],
    every: const Duration(seconds: 30),
  );

  @override
  Future<void> add(AuditEntry entry) async {}
}

class ServerDeviceRepository implements DeviceRepository {
  ServerDeviceRepository(this._api);
  final ServerApi _api;

  @override
  Stream<List<DeviceStatus>> watchAll() => _api.watch(
    {'devices'},
    () async => [
      for (final m in await _api.list('/api/devices'))
        // One account may have several devices.
        DeviceStatus.fromMap(m['id'] as String, m),
    ],
    empty: const [],
  );

  @override
  Future<void> report(DeviceStatus s) => _api.post('/api/devices/heartbeat', {
    'version': s.version,
    'platform': s.platform,
    'locale': s.locale,
  });
}

class ServerSettingsRepository implements SettingsRepository {
  ServerSettingsRepository(this._api);
  final ServerApi _api;

  Object? _sounds;

  @override
  Stream<AppSettings> watch() => _api.watch({'settings'}, () async {
    final m = (await _api.get('/api/settings') as Map).cast<String, Object?>();
    _sounds = m['sounds'];
    return AppSettings.fromMap(m);
  }, empty: const AppSettings());

  @override
  Future<void> save(AppSettings s) =>
      _api.put('/api/settings', {...s.toMap(), 'sounds': _sounds});

  // Backups are made and checked beside the server, not told to it.
  @override
  Stream<DateTime?> watchBackup() => Stream.value(null);
}

class ServerOrganRepository implements OrganRepository {
  ServerOrganRepository(this._api);
  final ServerApi _api;

  static const _path = '/api/organs';

  @override
  Stream<List<Organ>> watchAll() => _api.watch(
    {'organs'},
    () async => [
      for (final m in await _api.list(_path))
        Organ.fromMap(m['id'] as String, m),
    ],
    empty: const [],
  );

  @override
  Future<Organ> save(Organ o) async {
    final form = {...o.toMap(), 'version': o.version ?? 0};
    final m = o.id.isEmpty
        ? await _api.post(_path, form)
        : await _api.put('$_path/${o.id}', form);
    return Organ.fromMap((m as Map)['id'] as String, m.cast());
  }
}
