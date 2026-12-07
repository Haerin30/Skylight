import 'package:skylight/domain/models/major_event.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';

/// Computes major recurring Sky: COTL resets and bi-weekly Traveling Spirit cycles.
class ResetCountdownEngine {
  const ResetCountdownEngine();

  /// Known Thursday 00:00 PT anchor for the bi-weekly Traveling Spirit cycle.
  static DateTime get _tsAnchorUtc => SkyTime.pacificToUtc(2026, 1, 1);

  /// Computes Daily Reset, Eye of Eden Reset, and Traveling Spirit countdowns.
  List<MajorEventInfo> majorEventsAt(DateTime nowUtc) {
    final utcNow = nowUtc.toUtc();
    return [_dailyReset(utcNow), _edenReset(utcNow), _travelingSpirit(utcNow)];
  }

  MajorEventInfo _dailyReset(DateTime utcNow) {
    final pt = SkyTime.toPacific(utcNow);
    final nextDay = DateTime.utc(
      pt.year,
      pt.month,
      pt.day,
    ).add(const Duration(days: 1));
    final nextResetUtc = SkyTime.pacificToUtc(
      nextDay.year,
      nextDay.month,
      nextDay.day,
    );

    return MajorEventInfo(
      id: 'daily_reset',
      type: MajorEventType.dailyReset,
      title: 'Daily Reset',
      subtitle: 'Chevrons, Daily Quests & Candle Cakes refresh at 00:00 PT',
      targetUtc: nextResetUtc,
      isActive: false,
      statusLabel: 'Resets in',
    );
  }

  MajorEventInfo _edenReset(DateTime utcNow) {
    final pt = SkyTime.toPacific(utcNow);
    // Eden resets every Sunday at 00:00 PT.
    // Dart weekday: Mon=1 .. Sat=6, Sun=7.
    final daysUntilSunday = pt.weekday == DateTime.sunday
        ? 7
        : (DateTime.sunday - pt.weekday);
    final nextSunday = DateTime.utc(
      pt.year,
      pt.month,
      pt.day,
    ).add(Duration(days: daysUntilSunday));
    final nextEdenUtc = SkyTime.pacificToUtc(
      nextSunday.year,
      nextSunday.month,
      nextSunday.day,
    );

    return MajorEventInfo(
      id: 'eden_reset',
      type: MajorEventType.edenReset,
      title: 'Eye of Eden Reset',
      subtitle: 'Weekly Ascended Candle statues refresh Sunday 00:00 PT',
      targetUtc: nextEdenUtc,
      isActive: false,
      statusLabel: 'Resets in',
    );
  }

  MajorEventInfo _travelingSpirit(DateTime utcNow) {
    const cycleDays = 14;
    const visitDays = 4; // Thursday 00:00 PT -> Monday 00:00 PT (96h)

    final anchor = _tsAnchorUtc;
    final elapsedDays = utcNow.difference(anchor).inDays;
    var cycleIndex = elapsedDays >= 0
        ? elapsedDays ~/ cycleDays
        : ((elapsedDays + 1) ~/ cycleDays) - 1;

    DateTime cycleStartFor(int idx) {
      final ptAnchor = SkyTime.toPacific(anchor);
      final date = DateTime.utc(
        ptAnchor.year,
        ptAnchor.month,
        ptAnchor.day,
      ).add(Duration(days: idx * cycleDays));
      return SkyTime.pacificToUtc(date.year, date.month, date.day);
    }

    var startUtc = cycleStartFor(cycleIndex);
    var endUtc = startUtc.add(const Duration(days: visitDays));

    if (!utcNow.isBefore(endUtc)) {
      cycleIndex += 1;
      startUtc = cycleStartFor(cycleIndex);
      endUtc = startUtc.add(const Duration(days: visitDays));
    } else if (utcNow.isBefore(startUtc)) {
      // Edge case around DST boundaries.
      final prevStart = cycleStartFor(cycleIndex - 1);
      final prevEnd = prevStart.add(const Duration(days: visitDays));
      if (!utcNow.isBefore(prevStart) && utcNow.isBefore(prevEnd)) {
        startUtc = prevStart;
        endUtc = prevEnd;
      }
    }

    final isVisiting = !utcNow.isBefore(startUtc) && utcNow.isBefore(endUtc);

    return MajorEventInfo(
      id: 'traveling_spirit',
      type: MajorEventType.travelingSpirit,
      title: 'Traveling Spirit',
      subtitle: isVisiting
          ? 'Currently in Home / Aviary — grab Wing Buff & cosmetics before reset'
          : 'Visits every 2 weeks (Thursday 00:00 PT – Sunday 23:59 PT)',
      targetUtc: isVisiting ? endUtc : startUtc,
      isActive: isVisiting,
      statusLabel: isVisiting ? 'Departs in' : 'Arrives in',
    );
  }
}
