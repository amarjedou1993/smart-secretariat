import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models.dart';
import '../repositories.dart';
import 'server_api.dart';

/// Where the device keeps its session: Android's Keystore in the app.
abstract interface class Vault {
  Future<String?> read(String key);

  /// null removes it.
  Future<void> write(String key, String? value);
}

class DeviceVault implements Vault {
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } on Object catch (e) {
      // Restored on another device: its key is gone, so is the value.
      debugPrint('vault: ${e.runtimeType}');
      return null;
    }
  }

  @override
  Future<void> write(String key, String? value) => value == null
      ? _storage.delete(key: key)
      : _storage.write(key: key, value: value);
}

class MemoryVault implements Vault {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

class ServerAuthRepository implements AuthRepository {
  ServerAuthRepository(this._api, this._vault) {
    _subs = [
      _api.signedOut.listen((_) => _forgetSession()),
      // Back after a cut, or after the super-admin changed the account.
      _api.live
          .where((e) => e.topic == 'ready')
          .listen((_) => unawaited(_checkMe())),
    ];
    _restored = _restore();
  }

  final ServerApi _api;
  final Vault _vault;
  late final List<StreamSubscription<Object?>> _subs;
  late final Future<void> _restored;
  final _users = StreamController<AppUser?>.broadcast();
  final _deviceLost = StreamController<void>.broadcast();

  // One set per server: a tablet moved to another one starts afresh.
  String get _session => 'session@${_api.address}';
  String get _device => 'device@${_api.address}';

  /// The server no longer knows this tablet: it needs a new code.
  Stream<void> get deviceLost => _deviceLost.stream;

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _users.close();
    _deviceLost.close();
  }

  /// A tablet that restarts before the network does still opens: the server
  /// checks every request anyway.
  Future<void> _restore() async {
    final saved = await _vault.read(_session);
    if (saved == null) return;
    try {
      final m = (jsonDecode(saved) as Map).cast<String, Object?>();
      final user = _user(m['user']);
      _api
        ..open(m['token'] as String)
        ..user = user;
    } on Object catch (e) {
      // Written by another version of the app: sign in again.
      debugPrint('session: ${e.runtimeType}');
      await _vault.write(_session, null);
    }
  }

  static AppUser _user(Object? json) {
    final m = json as Map;
    return AppUser(
      uid: m['uid'] as String,
      personId: (m['personId'] as String?) ?? '',
      displayName: m['displayName'] as String,
      initials: (m['initials'] as String?) ?? '',
      role: Role.values.byName(m['role'] as String),
      email: m['email'] as String?,
    );
  }

  Future<void> _checkMe() async {
    try {
      final m = await _api.get('/api/auth/me');
      final before = _api.user, now = _user(m);
      if (!_api.isOpen || before == null) return;
      if (before.role == now.role &&
          before.personId == now.personId &&
          before.displayName == now.displayName) {
        return;
      }
      _api.user = now;
      final saved = await _vault.read(_session);
      if (saved != null) {
        final token = (jsonDecode(saved) as Map)['token'];
        await _vault.write(_session, jsonEncode({'token': token, 'user': m}));
      }
      _users.add(now);
    } on ServerFailure {
      // Signed out (told apart) or no network (asked again on return).
    }
  }

  @override
  AppUser? get currentUser => _api.user;

  @override
  Stream<AppUser?> watchUser() async* {
    await _restored;
    yield _api.user;
    yield* _users.stream;
  }

  Future<AppUser> _signIn(String path, Json body) async {
    final Map<Object?, Object?> m;
    try {
      m = await _api.post(path, body) as Map;
    } on ServerFailure catch (e) {
      throw AuthFailure(e.status == 0 ? 'network' : e.code);
    }
    final user = _user(m['user']);
    _api
      ..open(m['token'] as String)
      ..user = user;
    await _vault.write(_session, jsonEncode(m));
    _users.add(user);
    return user;
  }

  void _forgetSession() {
    unawaited(_vault.write(_session, null));
    _users.add(null);
  }

  @override
  Future<AppUser> signInWithEmail(String email, String password) =>
      _signIn('/api/auth/token', {'email': email.trim(), 'password': password});

  Future<Json?> _savedDevice() async {
    final saved = await _vault.read(_device);
    return saved == null ? null : (jsonDecode(saved) as Map).cast();
  }

  @override
  Future<DeviceProfile?> deviceProfile() async {
    final m = await _savedDevice();
    return m == null ? null : _profile(m);
  }

  static DeviceProfile _profile(Json m) => DeviceProfile(
    personId: (m['personId'] as String?) ?? '',
    displayName: m['displayName'] as String,
    initials: (m['initials'] as String?) ?? '',
  );

  @override
  Future<DeviceProfile> enrolDevice(String code) async {
    try {
      final m = await _api.post('/api/auth/device/enrol', {
        'code': code.trim(),
        'platform': defaultTargetPlatform.name,
      });
      await _vault.write(_device, jsonEncode(m));
      return _profile((m as Map).cast());
    } on ServerFailure catch (e) {
      throw AuthFailure(e.status == 0 ? 'network' : e.code);
    }
  }

  @override
  Future<AppUser> signInWithPin(DeviceProfile profile, String pin) async {
    final device = await _savedDevice();
    try {
      return await _signIn('/api/auth/device/sign-in', {
        'deviceToken': device?['deviceToken'] ?? '-',
        'pin': pin,
      });
    } on AuthFailure catch (e) {
      // Too many wrong PINs, or removed by the super-admin.
      if (e.code == 'wrong-code') await forgetDevice();
      rethrow;
    }
  }

  @override
  Future<void> forgetDevice() async {
    await _vault.write(_device, null);
    _deviceLost.add(null);
  }

  /// Without internet no e-mail leaves: the super-admin gives a new password.
  @override
  Future<void> sendPasswordReset(
    String email, {
    String languageCode = 'fr',
  }) async => throw const AuthFailure('ask-admin');

  @override
  Future<void> signOut() async {
    final told = _api.post('/api/auth/logout');
    _api.close();
    _forgetSession();
    // Out on this device in any case; the server ends the session too if it
    // can be reached.
    await told.then((_) {}, onError: (_) {});
  }
}
