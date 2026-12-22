import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'providers.dart';

/// Administration: the audit log (who did what), the office devices and
/// the installation settings.

const _buildId = String.fromEnvironment('BUILD', defaultValue: 'dev');

final _roleProvider = Provider<Role?>(
  (ref) => ref.watch(currentUserProvider.select((u) => u.value?.role)),
);

/// The last 500 actions, newest first (super-admin only).
final auditLogProvider = StreamProvider<List<AuditEntry>>((ref) {
  final role = ref.watch(_roleProvider);
  if (role == null) return const Stream.empty();
  if (role != Role.superAdmin) return Stream.value(const []);
  return ref.watch(auditRepositoryProvider).watchRecent();
});

/// Every office device, as it last reported (super-admin only).
final devicesProvider = StreamProvider<List<DeviceStatus>>((ref) {
  final role = ref.watch(_roleProvider);
  if (role == null) return const Stream.empty();
  if (role != Role.superAdmin) return Stream.value(const []);
  return ref.watch(deviceRepositoryProvider).watchAll();
});

final _settingsStreamProvider = StreamProvider<AppSettings>((ref) {
  if (ref.watch(_roleProvider) == null) {
    return Stream.value(const AppSettings());
  }
  return ref.watch(settingsRepositoryProvider).watch();
});

/// The last backup (super-admin only); null when nobody told.
final lastBackupProvider = StreamProvider<DateTime?>((ref) {
  if (ref.watch(_roleProvider) != Role.superAdmin) return Stream.value(null);
  return ref.watch(settingsRepositoryProvider).watchBackup();
});

/// Installation settings; defaults until they are loaded.
final settingsProvider = Provider<AppSettings>(
  (ref) => ref.watch(_settingsStreamProvider).value ?? const AppSettings(),
);

/// Is this module switched on? (Everything is, by default.)
final moduleOnProvider = Provider.family<bool, AppModule>(
  (ref, m) => ref.watch(settingsProvider.select((s) => s.has(m))),
);

/// The switched-off modules.
final modulesOffProvider = Provider<Set<AppModule>>(
  (ref) => ref.watch(settingsProvider.select((s) => s.modulesOff)),
);

final auditProvider = Provider<AuditLog>(AuditLog.new);

/// Writes the audit log. Never blocks nor fails the action it traces.
class AuditLog {
  AuditLog(this._ref);
  final Ref _ref;

  void record(AuditAction action, String target, {String? detail}) {
    final me = _ref.read(currentUserProvider).value;
    if (me == null) return;
    final entry = AuditEntry(
      id: '',
      at: _ref.read(clockProvider)(),
      action: action,
      actorUid: me.uid,
      actorName: me.displayName,
      target: target,
      detail: detail,
    );
    unawaited(
      _ref
          .read(auditRepositoryProvider)
          .add(entry)
          .catchError((Object e) => debugPrint('audit: $e')),
    );
  }
}

final settingsServiceProvider = Provider<SettingsService>(SettingsService.new);

class SettingsService {
  SettingsService(this._ref);
  final Ref _ref;

  Future<void> save(AppSettings s) async {
    await _ref.read(settingsRepositoryProvider).save(s);
    _ref.read(auditProvider).record(AuditAction.settingsChanged, '');
  }
}

/// Office devices report themselves every minute while the app is open, so
/// the super-admin sees which posts are live. Watched by the alerts layer.
final deviceHeartbeatProvider = Provider<void>((ref) {
  if (ref.watch(surfaceProvider) != Surface.device) return;
  final me = ref.watch(currentUserProvider).value;
  if (me == null) return;
  final locale = ref.watch(localeProvider).languageCode;

  Future<void> beat() => ref
      .read(deviceRepositoryProvider)
      .report(
        DeviceStatus(
          uid: me.uid,
          name: me.displayName,
          role: me.role,
          personId: me.personId,
          lastSeen: ref.read(clockProvider)(),
          version: _buildId,
          platform: defaultTargetPlatform.name,
          locale: locale,
        ),
      )
      .catchError((Object e) => debugPrint('heartbeat: $e'));

  unawaited(beat());
  final timer = Timer.periodic(const Duration(minutes: 1), (_) => beat());
  ref.onDispose(timer.cancel);
});
