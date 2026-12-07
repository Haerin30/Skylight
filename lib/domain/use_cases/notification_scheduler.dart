import 'package:skylight/domain/models/reminder_settings.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:skylight/domain/use_cases/wax_schedule_engine.dart';

/// A concrete notification or looping alarm queued for local scheduling.
class ScheduledAlert {
  const ScheduledAlert({
    required this.id,
    required this.title,
    required this.body,
    required this.fireAtUtc,
    required this.priority,
    required this.payload,
    this.mode = WaxAlertMode.notification,
  });

  final int id;
  final String title;
  final String body;
  final DateTime fireAtUtc;

  /// Higher number = kept first when trimming to the iOS notification cap.
  final int priority;
  final String payload;
  final WaxAlertMode mode;

  bool get isAlarm => mode == WaxAlertMode.alarm;
}

/// Builds a rolling 36-hour wax alert queue capped at [maxQueuedAlerts] (48)
/// so iOS's 64 pending local notification limit is never exceeded.
class NotificationScheduler {
  const NotificationScheduler({this.waxEngine = const WaxScheduleEngine()});

  static const int maxQueuedAlerts = 48;

  final WaxScheduleEngine waxEngine;

  List<ScheduledAlert> buildQueue({
    required DateTime nowUtc,
    required ReminderSettings settings,
    required DailyChecklist checklist,
    Duration horizon = const Duration(hours: 36),
  }) {
    final utcNow = nowUtc.toUtc();
    final todayKey = SkyTime.pacificDateKey(utcNow);
    final lead = Duration(minutes: settings.leadMinutes.clamp(0, 60));
    final candidates = <ScheduledAlert>[];

    final waxOccurrences = waxEngine.upcomingEvents(utcNow, horizon: horizon);
    for (final occ in waxOccurrences) {
      final mode = settings.alertModeFor(occ.type);
      if (mode == WaxAlertMode.off) continue;

      final occDateKey = SkyTime.pacificDateKey(occ.startUtc);
      if (settings.muteAfterDailyCap &&
          occDateKey == todayKey &&
          checklist.pacificDateKey == todayKey &&
          checklist.isCappedFor(occ.type)) {
        continue;
      }

      final fireAtUtc = occ.startUtc.subtract(lead);
      if (!fireAtUtc.isAfter(utcNow)) continue;
      final displayFireTime = SkyTime.toDisplayTime(
        fireAtUtc,
        settings.displayTimezone,
      );
      if (settings.isInQuietHours(displayFireTime)) continue;

      final leadText = settings.leadMinutes == 0
          ? 'starting now'
          : 'starts in ${settings.leadMinutes} min';
      final isAlarm = mode == WaxAlertMode.alarm;
      candidates.add(
        ScheduledAlert(
          id: _stableId('wax_${occ.type.id}', occ.startUtc),
          title: isAlarm
              ? 'ALARM: ${occ.type.title} $leadText'
              : '${occ.type.title} $leadText',
          body: '${occ.type.realm.name} — ${occ.type.area}',
          fireAtUtc: fireAtUtc,
          priority: isAlarm ? 35 : 20,
          payload: 'wax:${occ.type.id}:${mode.id}',
          mode: mode,
        ),
      );
    }

    candidates.sort((a, b) {
      final pCmp = b.priority.compareTo(a.priority);
      if (pCmp != 0) return pCmp;
      return a.fireAtUtc.compareTo(b.fireAtUtc);
    });

    final capped = candidates.take(maxQueuedAlerts).toList()
      ..sort((a, b) => a.fireAtUtc.compareTo(b.fireAtUtc));
    return capped;
  }

  int _stableId(String prefix, DateTime utc) {
    final key = '$prefix:${utc.millisecondsSinceEpoch ~/ 60000}';
    return key.hashCode & 0x7FFFFFFF;
  }
}
