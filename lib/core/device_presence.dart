import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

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
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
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
  }

  /// Shown only when the app is not in front; in front, the full-screen
  /// alert already does the job.
  Future<void> notify(String title, String body) async {
    final state = WidgetsBinding.instance.lifecycleState;
    if (!_ready || state == AppLifecycleState.resumed) return;
    try {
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
