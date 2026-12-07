import 'package:skylight/data/services/notification_service.dart';
import 'package:skylight/data/services/storage_service.dart';
import 'package:skylight/domain/models/reminder_settings.dart';
import 'package:skylight/domain/use_cases/notification_scheduler.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';

/// Repository managing reminder preferences, daily wax cap progress, and OS alerts.
class ReminderRepository {
  ReminderRepository({
    required StorageService storageService,
    required NotificationService notificationService,
    this._scheduler = const NotificationScheduler(),
  }) : _storage = storageService,
       _notifications = notificationService;

  static const _settingsKey = 'skylight_reminder_settings_v1';
  static const _checklistKey = 'skylight_daily_checklist_v1';

  final StorageService _storage;
  final NotificationService _notifications;
  final NotificationScheduler _scheduler;

  Future<ReminderSettings> loadSettings() async {
    final json = await _storage.readJsonMap(_settingsKey);
    if (json == null) return const ReminderSettings();
    return ReminderSettings.fromJson(json);
  }

  Future<void> saveSettings(ReminderSettings settings) async {
    await _storage.writeJsonMap(_settingsKey, settings.toJson());
  }

  /// Loads today's Pacific-day checklist, automatically resetting if a new
  /// Sky day (`00:00 PT`) has started since the last save.
  Future<DailyChecklist> loadChecklist(DateTime nowUtc) async {
    final todayKey = SkyTime.pacificDateKey(nowUtc);
    final json = await _storage.readJsonMap(_checklistKey);
    if (json == null) {
      return DailyChecklist(pacificDateKey: todayKey);
    }
    final saved = DailyChecklist.fromJson(json);
    if (saved.pacificDateKey != todayKey) {
      final fresh = DailyChecklist(pacificDateKey: todayKey);
      await saveChecklist(fresh);
      return fresh;
    }
    return saved;
  }

  Future<void> saveChecklist(DailyChecklist checklist) async {
    await _storage.writeJsonMap(_checklistKey, checklist.toJson());
  }

  Future<bool> requestNotificationPermission({bool requestExactAlarms = true}) {
    return _notifications.requestPermissions(
      requestExactAlarms: requestExactAlarms,
    );
  }

  Future<bool> scheduleTestAlarm({
    Duration delay = const Duration(seconds: 10),
  }) {
    return _notifications.scheduleTestAlarm(delay: delay);
  }

  /// Rebuilds the rolling 36-hour alert queue and syncs with the OS scheduler.
  Future<List<ScheduledAlert>> syncNotifications({
    required DateTime nowUtc,
    required ReminderSettings settings,
    required DailyChecklist checklist,
  }) async {
    final queue = _scheduler.buildQueue(
      nowUtc: nowUtc,
      settings: settings,
      checklist: checklist,
    );
    await _notifications.syncQueue(queue);
    return queue;
  }
}
