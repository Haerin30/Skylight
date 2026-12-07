import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:skylight/domain/use_cases/notification_scheduler.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:timezone/timezone.dart' as tz;

/// Wraps [FlutterLocalNotificationsPlugin] for scheduling SkyLight reminders.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        'skylight_events',
        'SkyLight Event Reminders',
        channelDescription:
            'Wax events, Shard Eruptions, and Sky reset alerts.',
        importance: Importance.high,
        priority: Priority.high,
      );

  static const DarwinNotificationDetails _darwinDetails =
      DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

  static const NotificationDetails _details = NotificationDetails(
    android: _androidDetails,
    iOS: _darwinDetails,
    macOS: _darwinDetails,
  );

  /// Initializes platform notification channels; no-ops gracefully on unsupported hosts.
  Future<void> initialize() async {
    if (_initialized) return;
    SkyTime.ensureInitialized();

    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.macOS)) {
        await _plugin.initialize(settings: settings);
      }
      _initialized = true;
    } catch (_) {
      // Safe fallback in widget tests or platforms without native notification bindings.
      _initialized = false;
    }
  }

  /// Requests OS notification permission when supported.
  Future<bool> requestPermissions() async {
    await initialize();
    if (!_initialized || kIsWeb) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.requestNotificationsPermission() ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  /// Replaces all pending local notifications with the latest rolling [alerts] queue.
  Future<int> syncQueue(List<ScheduledAlert> alerts) async {
    await initialize();
    if (!_initialized || kIsWeb) return alerts.length;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.macOS) {
      return alerts.length;
    }

    try {
      await _plugin.cancelAll();
      var scheduled = 0;
      for (final alert in alerts) {
        final scheduledDate = tz.TZDateTime.from(alert.fireAtUtc, tz.UTC);
        await _plugin.zonedSchedule(
          id: alert.id,
          title: alert.title,
          body: alert.body,
          scheduledDate: scheduledDate,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: alert.payload,
        );
        scheduled += 1;
      }
      return scheduled;
    } catch (_) {
      return 0;
    }
  }
}
