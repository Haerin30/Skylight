import 'package:skylight/domain/models/reminder_settings.dart';
import 'package:skylight/domain/models/shard_info.dart';
import 'package:skylight/domain/use_cases/shard_eruption_engine.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:skylight/domain/use_cases/wax_schedule_engine.dart';

/// A concrete notification queued for local scheduling.
class ScheduledAlert {
  const ScheduledAlert({
    required this.id,
    required this.title,
    required this.body,
    required this.fireAtUtc,
    required this.priority,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final DateTime fireAtUtc;

  /// Higher number = kept first when trimming to the iOS notification cap.
  final int priority;
  final String payload;
}

/// Builds a rolling 36-hour notification queue capped at [maxQueuedAlerts] (48)
/// so iOS's 64 pending local notification limit is never exceeded.
class NotificationScheduler {
  const NotificationScheduler({
    this.waxEngine = const WaxScheduleEngine(),
    this.shardEngine = const ShardEruptionEngine(),
  });

  static const int maxQueuedAlerts = 48;

  final WaxScheduleEngine waxEngine;
  final ShardEruptionEngine shardEngine;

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

    // 1. Wax event alerts
    final waxOccurrences = waxEngine.upcomingEvents(utcNow, horizon: horizon);
    for (final occ in waxOccurrences) {
      if (!settings.enabledWaxEvents.contains(occ.type)) continue;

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
      candidates.add(
        ScheduledAlert(
          id: _stableId('wax_${occ.type.id}', occ.startUtc),
          title: '${occ.type.title} $leadText',
          body: '${occ.type.realm.name} — ${occ.type.area}',
          fireAtUtc: fireAtUtc,
          priority: 20,
          payload: 'wax:${occ.type.id}',
        ),
      );
    }

    // 2. Shard eruption alerts
    if (settings.shardRemindersEnabled) {
      final days = shardEngine.forecastDays(utcNow, days: 2);
      for (final day in days) {
        if (!day.hasShard || day.color == null || day.realm == null) continue;
        if (settings.redShardsOnly && day.color != ShardColor.red) continue;

        final dayKey =
            '${day.pacificDate.year}-${day.pacificDate.month.toString().padLeft(2, '0')}-${day.pacificDate.day.toString().padLeft(2, '0')}';
        if (settings.muteAfterDailyCap &&
            dayKey == todayKey &&
            checklist.pacificDateKey == todayKey &&
            checklist.shardDone) {
          continue;
        }

        for (final window in day.windows) {
          final fireAtUtc = window.landUtc.subtract(lead);
          if (!fireAtUtc.isAfter(utcNow)) continue;
          if (fireAtUtc.isAfter(utcNow.add(horizon))) continue;
          final displayFireTime = SkyTime.toDisplayTime(
            fireAtUtc,
            settings.displayTimezone,
          );
          if (settings.isInQuietHours(displayFireTime)) continue;

          final isRed = day.color == ShardColor.red;
          candidates.add(
            ScheduledAlert(
              id: _stableId('shard', window.landUtc),
              title: '${day.color!.label} landing soon',
              body: '${day.realm!.name} (${day.area}) • ${day.rewardLabel}',
              fireAtUtc: fireAtUtc,
              priority: isRed ? 40 : 25,
              payload: 'shard:$dayKey',
            ),
          );
        }
      }
    }

    // Keep highest-priority earliest alerts under iOS cap, then sort by fire time.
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
