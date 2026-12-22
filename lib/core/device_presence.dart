import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'theme/scheme.dart' show brandAccent;

/// Office tablets run the app all day ("always on", chosen for the trial
/// network without internet): the screen stays on while the app is open, and
/// if someone leaves the app, alerts still show as system notifications with
/// sound while the app keeps its live connection in the background.
class DevicePresence {
  DevicePresence();

  final _notifications = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  int _nextId = 1;

  static const _channel = AndroidNotificationDetails(
    'alerts',
    'Alertes du cabinet',
    channelDescription: 'Convocations et arrivées de visiteurs',
    // Android draws only the alpha of a status-bar icon: a white « S » on
    // transparent, never the full launcher square (a black blob).
    icon: '@drawable/ic_stat_s',
    color: brandAccent,
    importance: Importance.max,
    priority: Priority.max,
    category: AndroidNotificationCategory.call,
    fullScreenIntent: true,
    playSound: true,
    enableVibration: true,
  );

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> start() async {
    if (!_android) return;
    try {
      await WakelockPlus.enable();
      await _notifications.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_s'),
        ),
      );
      await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      _ready = true;
    } on Object {
      // Not fatal: in-app alerts still work.
    }
    await _stayConnected();
  }

  /// Without push (the ministry LAN has no internet), the app only hears a
  /// call or an alert while its process runs. A foreground service (a quiet
  /// "connected" line in the notification shade) keeps Android from
  /// freezing it once the screen is off or another app is in front. Swiping
  /// the app away from recent apps still stops it.
  Future<void> _stayConnected() async {
    try {
      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'presence',
          channelName: 'Connexion du cabinet',
          channelDescription:
              'Garde la connexion pour recevoir appels et alertes',
          onlyAlertOnce: true,
        ),
        iosNotificationOptions: const IOSNotificationOptions(),
        foregroundTaskOptions: ForegroundTaskOptions(
          eventAction: ForegroundTaskEventAction.nothing(),
          allowWakeLock: true,
          allowWifiLock: true,
        ),
      );
      if (!await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
        await FlutterForegroundTask.requestIgnoreBatteryOptimization();
      }
      if (await FlutterForegroundTask.isRunningService) return;
      await FlutterForegroundTask.startService(
        serviceId: 700,
        serviceTypes: const [ForegroundServiceTypes.remoteMessaging],
        notificationTitle: 'Smart Secretariat',
        notificationText: 'Connecté : appels et alertes actifs',
        notificationIcon: const NotificationIcon(
          metaDataName: 'mr.smartsecretariat.STAT_ICON',
          backgroundColor: brandAccent,
        ),
      );
    } on Object {
      // Not fatal: alerts still ring while the app is open.
    }
  }

  /// Shown only when the app is not in front; in front, the full-screen
  /// alert already does the job.
  Future<void> notify(String title, String body) async {
    final state = WidgetsBinding.instance.lifecycleState;
    if (!_ready || state == AppLifecycleState.resumed) return;
    try {
      FlutterForegroundTask.wakeUpScreen();
      await _notifications.show(
        id: _nextId++,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(android: _channel),
      );
    } on Object {
      // Ignore: the in-app alert is shown when the app comes back.
    }
  }
}

final devicePresenceProvider = Provider<DevicePresence>(
  (ref) => DevicePresence(),
);
