import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:skylight/domain/use_cases/notification_scheduler.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:timezone/timezone.dart' as tz;

/// Wraps [FlutterLocalNotificationsPlugin] for both gentle notifications and
/// looping high-priority alarms (Android Alarm audio stream + FLAG_INSISTENT).
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  /// Android `Notification.FLAG_INSISTENT` (4) loops the alarm sound/vibration
  /// continuously until the user taps or dismisses the alert.
  static const int _androidFlagInsistent = 4;

  static const int _testAlarmNotificationId = 999001;

  static const AndroidNotificationDetails _standardAndroidDetails =
      AndroidNotificationDetails(
        'skylight_events',
        'SkyLight Event Reminders',
        channelDescription: 'Gentle reminders for Sky wax events.',
        importance: Importance.high,
        priority: Priority.high,
      );

  static AndroidNotificationDetails _alarmAndroidDetails() {
    return AndroidNotificationDetails(
      'skylight_alarms_v1',
      'SkyLight Wax Alarms',
      channelDescription:
          'Loud looping alarms on the Alarm volume stream for wax events.',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 600, 300, 600, 300, 900]),
      additionalFlags: Int32List.fromList([_androidFlagInsistent]),
      autoCancel: true,
      actions: const [
        AndroidNotificationAction(
          'dismiss_alarm',
          'Dismiss Alarm',
          cancelNotification: true,
        ),
      ],
    );
  }

  static const DarwinNotificationDetails _standardDarwinDetails =
      DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

  static const DarwinNotificationDetails _alarmDarwinDetails =
      DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      );

  static const NotificationDetails _standardDetails = NotificationDetails(
    android: _standardAndroidDetails,
    iOS: _standardDarwinDetails,
    macOS: _standardDarwinDetails,
  );

  static NotificationDetails _alarmDetails() => NotificationDetails(
    android: _alarmAndroidDetails(),
    iOS: _alarmDarwinDetails,
    macOS: _alarmDarwinDetails,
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
      _initialized = false;
    }
  }

  /// Requests OS notification + Android exact-alarm permissions when supported.
  Future<bool> requestPermissions({bool requestExactAlarms = true}) async {
    await initialize();
    if (!_initialized || kIsWeb) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final notifGranted =
            await android?.requestNotificationsPermission() ?? false;
        if (requestExactAlarms) {
          final canExact = await android?.canScheduleExactNotifications();
          if (canExact == false) {
            await android?.requestExactAlarmsPermission();
          }
        }
        return notifGranted;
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

  /// Replaces all pending local alerts with the latest rolling [alerts] queue.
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
      final exactAllowed = await _canUseExactAlarms();
      final alarmDetails = _alarmDetails();

      var scheduled = 0;
      for (final alert in alerts) {
        final scheduledDate = tz.TZDateTime.from(alert.fireAtUtc, tz.UTC);
        final scheduleMode = alert.isAlarm && exactAllowed
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle;
        await _plugin.zonedSchedule(
          id: alert.id,
          title: alert.title,
          body: alert.body,
          scheduledDate: scheduledDate,
          notificationDetails: alert.isAlarm ? alarmDetails : _standardDetails,
          androidScheduleMode: scheduleMode,
          payload: alert.payload,
        );
        scheduled += 1;
      }
      return scheduled;
    } catch (_) {
      return 0;
    }
  }

  /// Schedules a one-off looping test alarm [delay] seconds from now so the user
  /// can verify Alarm stream volume, vibration, and exact-alarm timing on device.
  Future<bool> scheduleTestAlarm({
    Duration delay = const Duration(seconds: 10),
  }) async {
    await initialize();
    if (!_initialized || kIsWeb) return false;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.macOS) {
      return false;
    }

    try {
      final exactAllowed = await _canUseExactAlarms();
      final fireAtUtc = DateTime.now().toUtc().add(delay);
      final scheduledDate = tz.TZDateTime.from(fireAtUtc, tz.UTC);

      await _plugin.zonedSchedule(
        id: _testAlarmNotificationId,
        title: 'ALARM: SkyLight Test Alarm',
        body: 'Wax alarms play on your Alarm volume stream until dismissed.',
        scheduledDate: scheduledDate,
        notificationDetails: _alarmDetails(),
        androidScheduleMode: exactAllowed
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'test_alarm',
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _canUseExactAlarms() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }
}
