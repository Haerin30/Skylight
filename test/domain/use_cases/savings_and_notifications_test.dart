import 'package:flutter_test/flutter_test.dart';
import 'package:skylight/domain/models/major_event.dart';
import 'package:skylight/domain/models/planner_models.dart';
import 'package:skylight/domain/models/reminder_settings.dart';
import 'package:skylight/domain/models/wax_event.dart';
import 'package:skylight/domain/use_cases/notification_scheduler.dart';
import 'package:skylight/domain/use_cases/reset_countdown_engine.dart';
import 'package:skylight/domain/use_cases/savings_calculator.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';

void main() {
  setUpAll(SkyTime.ensureInitialized);

  group('SavingsCalculator', () {
    const calc = SavingsCalculator();

    test('reports affordable when wallet covers all unpurchased items', () {
      final now = DateTime.utc(2026, 12, 7);
      final result = calc.evaluate(
        wallet: const CurrencyWallet(
          candles: 100,
          hearts: 20,
          ascendedCandles: 5,
        ),
        items: const [
          WishlistItem(
            id: '1',
            title: 'Cape',
            category: 'TS',
            candlesCost: 75,
            ascendedCost: 2,
          ),
        ],
        nowUtc: now,
      );

      expect(result.status, AffordabilityStatus.affordable);
      expect(result.missingCandles, 0);
      expect(result.daysToFarmCandles, 0);
    });

    test('reports tight or short when deadline requires faster farming', () {
      final now = DateTime.utc(2026, 12, 7);
      final result = calc.evaluate(
        wallet: const CurrencyWallet(candles: 10, dailyCandleRate: 10),
        items: [
          WishlistItem(
            id: '1',
            title: 'Expensive Cape',
            category: 'TS',
            candlesCost: 130,
            deadlineUtc: now.add(const Duration(days: 3)),
          ),
        ],
        nowUtc: now,
      );

      // Missing 120 candles in 3 days = 40/day (> 20 soft cap) -> short
      expect(result.status, AffordabilityStatus.short);
      expect(result.missingCandles, 120);
      expect(result.requiredDailyCandlesForDeadline, 40.0);
    });
  });

  group('ResetCountdownEngine', () {
    const engine = ResetCountdownEngine();

    test('computes Daily, Sunday Eden, and Traveling Spirit milestones', () {
      // Monday Dec 7, 2026 at 12:00 PT
      final nowUtc = SkyTime.pacificToUtc(2026, 12, 7, 12, 0);
      final events = engine.majorEventsAt(nowUtc);

      final daily = events.firstWhere(
        (e) => e.type == MajorEventType.dailyReset,
      );
      final eden = events.firstWhere((e) => e.type == MajorEventType.edenReset);
      final ts = events.firstWhere(
        (e) => e.type == MajorEventType.travelingSpirit,
      );

      expect(daily.targetUtc, SkyTime.pacificToUtc(2026, 12, 8, 0, 0));
      // Next Sunday after Monday Dec 7 is Sunday Dec 13 at 00:00 PT
      expect(eden.targetUtc, SkyTime.pacificToUtc(2026, 12, 13, 0, 0));
      expect(ts.targetUtc.isAfter(nowUtc), isTrue);
    });
  });

  group('NotificationScheduler', () {
    const scheduler = NotificationScheduler();

    test('caps rolling queue at 48 alerts and mutes capped daily events', () {
      final nowUtc = SkyTime.pacificToUtc(2026, 12, 7, 0, 0);
      final todayKey = SkyTime.pacificDateKey(nowUtc);

      final settings = const ReminderSettings(
        enabledWaxEvents: {
          WaxEventType.geyser,
          WaxEventType.grandma,
          WaxEventType.turtle,
        },
        quietHoursEnabled: false,
        muteAfterDailyCap: true,
        leadMinutes: 5,
      );

      final checklist = DailyChecklist(
        pacificDateKey: todayKey,
        geyserVisits:
            WaxEventType.geyser.dailyCapVisits, // Geyser capped today!
      );

      final queue = scheduler.buildQueue(
        nowUtc: nowUtc,
        settings: settings,
        checklist: checklist,
        horizon: const Duration(hours: 24),
      );

      expect(
        queue.length,
        lessThanOrEqualTo(NotificationScheduler.maxQueuedAlerts),
      );
      // No Geyser alerts should be queued for today's Pacific date.
      final todaysGeyserAlerts = queue.where(
        (a) =>
            a.payload == 'wax:geyser' &&
            SkyTime.pacificDateKey(
                  a.fireAtUtc.add(const Duration(minutes: 5)),
                ) ==
                todayKey,
      );
      expect(todaysGeyserAlerts, isEmpty);
    });
  });
}
