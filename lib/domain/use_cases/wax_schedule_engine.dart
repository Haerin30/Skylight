import 'package:skylight/domain/models/wax_event.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:timezone/timezone.dart' as tz;

/// Pure Dart scheduler for Sky: COTL's recurring Social Light / wax events.
class WaxScheduleEngine {
  const WaxScheduleEngine();

  /// Returns all active and upcoming wax events between [nowUtc] and
  /// `nowUtc + horizon`, sorted chronologically by start time.
  List<WaxEventOccurrence> upcomingEvents(
    DateTime nowUtc, {
    Duration horizon = const Duration(hours: 24),
  }) {
    final utcNow = nowUtc.toUtc();
    final endHorizonUtc = utcNow.add(horizon);
    final ptStart = SkyTime.toPacific(utcNow.subtract(const Duration(hours: 1)));

    // Anchor cleanly on the Pacific hour boundary before now.
    var cursorPt = tz.TZDateTime(
      SkyTime.pacificLocation,
      ptStart.year,
      ptStart.month,
      ptStart.day,
      ptStart.hour,
    );

    final results = <WaxEventOccurrence>[];
    final maxSteps = horizon.inHours + 4;

    for (var i = 0; i < maxSteps; i++) {
      final hour = cursorPt.hour;
      final weekday = cursorPt.weekday;

      if (hour.isEven) {
        _addIfInWindow(
          results,
          WaxEventType.geyser,
          cursorPt.add(const Duration(minutes: 5)),
          utcNow,
          endHorizonUtc,
        );
        _addIfInWindow(
          results,
          WaxEventType.grandma,
          cursorPt.add(const Duration(minutes: 35)),
          utcNow,
          endHorizonUtc,
        );
        _addIfInWindow(
          results,
          WaxEventType.turtle,
          cursorPt.add(const Duration(minutes: 50)),
          utcNow,
          endHorizonUtc,
        );
      } else if (weekday == DateTime.friday ||
          weekday == DateTime.saturday ||
          weekday == DateTime.sunday) {
        _addIfInWindow(
          results,
          WaxEventType.dreamsSkater,
          cursorPt,
          utcNow,
          endHorizonUtc,
        );
      }

      cursorPt = cursorPt.add(const Duration(hours: 1));
    }

    results.sort((a, b) => a.startUtc.compareTo(b.startUtc));
    return results;
  }

  /// Returns the currently active event (if any), otherwise the next upcoming one.
  WaxEventOccurrence? nextOrActiveEvent(DateTime nowUtc) {
    final events = upcomingEvents(nowUtc, horizon: const Duration(hours: 6));
    if (events.isEmpty) return null;
    for (final event in events) {
      if (event.isActiveAt(nowUtc.toUtc())) return event;
    }
    return events.first;
  }

  /// Returns the next occurrence of a specific [WaxEventType].
  WaxEventOccurrence nextOccurrenceOf(WaxEventType type, DateTime nowUtc) {
    // Dreams Skater only occurs Fri–Sun, so search up to 7 days ahead.
    final events = upcomingEvents(nowUtc, horizon: const Duration(days: 7));
    return events.firstWhere((e) => e.type == type);
  }

  void _addIfInWindow(
    List<WaxEventOccurrence> target,
    WaxEventType type,
    tz.TZDateTime startPt,
    DateTime nowUtc,
    DateTime endHorizonUtc,
  ) {
    final startUtc = startPt.toUtc();
    final endUtc = startUtc.add(type.duration);
    if (endUtc.isAfter(nowUtc) && !startUtc.isAfter(endHorizonUtc)) {
      target.add(
        WaxEventOccurrence(
          type: type,
          startUtc: startUtc,
          endUtc: endUtc,
        ),
      );
    }
  }
}
