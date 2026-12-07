import 'package:flutter_test/flutter_test.dart';
import 'package:skylight/domain/models/reminder_settings.dart';
import 'package:skylight/domain/models/wax_event.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:skylight/domain/use_cases/wax_schedule_engine.dart';
import 'package:skylight/ui/core/widgets/sky_widgets.dart';

void main() {
  setUpAll(SkyTime.ensureInitialized);

  group('WaxScheduleEngine', () {
    const engine = WaxScheduleEngine();

    test(
      'schedules Geyser, Grandma, and Turtle on even Pacific hours (PST)',
      () {
        // Monday, Dec 7, 2026 at 00:00 PST (UTC-8 -> 08:00 UTC)
        final nowUtc = SkyTime.pacificToUtc(2026, 12, 7, 0, 0);
        final events = engine.upcomingEvents(
          nowUtc,
          horizon: const Duration(hours: 2),
        );

        expect(events.length, greaterThanOrEqualTo(3));
        expect(events[0].type, WaxEventType.geyser);
        expect(events[0].startUtc, SkyTime.pacificToUtc(2026, 12, 7, 0, 5));
        expect(events[1].type, WaxEventType.grandma);
        expect(events[1].startUtc, SkyTime.pacificToUtc(2026, 12, 7, 0, 35));
        expect(events[2].type, WaxEventType.turtle);
        expect(events[2].startUtc, SkyTime.pacificToUtc(2026, 12, 7, 0, 50));
      },
    );

    test('handles Pacific Daylight Time (PDT, UTC-7) without drift', () {
      // Wednesday, July 15, 2026 at 02:00 PDT (UTC-7 -> 09:00 UTC)
      final nowUtc = SkyTime.pacificToUtc(2026, 7, 15, 2, 0);
      final next = engine.nextOrActiveEvent(nowUtc);

      expect(next, isNotNull);
      expect(next!.type, WaxEventType.geyser);
      expect(next.startUtc, DateTime.utc(2026, 7, 15, 9, 5));
    });

    test('includes Dreams Skater only on Fri–Sun odd Pacific hours', () {
      // Friday, Dec 11, 2026 at 00:55 PT -> Skater starts at 01:00 PT
      final fridayUtc = SkyTime.pacificToUtc(2026, 12, 11, 0, 55);
      final fridayEvents = engine.upcomingEvents(
        fridayUtc,
        horizon: const Duration(hours: 2),
      );
      expect(
        fridayEvents.any((e) => e.type == WaxEventType.dreamsSkater),
        isTrue,
      );

      // Tuesday, Dec 8, 2026 at 00:55 PT -> No Dreams Skater
      final tuesdayUtc = SkyTime.pacificToUtc(2026, 12, 8, 0, 55);
      final tuesdayEvents = engine.upcomingEvents(
        tuesdayUtc,
        horizon: const Duration(hours: 2),
      );
      expect(
        tuesdayEvents.any((e) => e.type == WaxEventType.dreamsSkater),
        isFalse,
      );
    });

    test(
      'converts Sky schedules accurately to Philippine Time (PHT, UTC+8)',
      () {
        // PST winter: 00:05 PST -> 16:05 (4:05 PM) PHT
        final winterGeyserUtc = SkyTime.pacificToUtc(2026, 12, 7, 0, 5);
        final winterPht = SkyTime.toDisplayTime(
          winterGeyserUtc,
          SkyDisplayTimezone.philippines,
        );
        expect(winterPht.hour, 16);
        expect(winterPht.minute, 5);

        // PDT summer: 00:05 PDT -> 15:05 (3:05 PM) PHT
        final summerGeyserUtc = SkyTime.pacificToUtc(2026, 7, 15, 0, 5);
        final summerPht = SkyTime.toDisplayTime(
          summerGeyserUtc,
          SkyDisplayTimezone.philippines,
        );
        expect(summerPht.hour, 15);
        expect(summerPht.minute, 5);

        // Regression: 11:23 AM PHT (03:23 UTC) -> next Geyser is 12:05 PM PHT (NOT 4:05 AM UTC)
        final elevenTwentyThreePhtInUtc = DateTime.utc(2026, 12, 7, 3, 23);
        final nextGeyser = engine.nextOrActiveEvent(elevenTwentyThreePhtInUtc)!;
        expect(nextGeyser.type, WaxEventType.geyser);
        expect(nextGeyser.startUtc.runtimeType, DateTime);
        expect(nextGeyser.startUtc.isUtc, isTrue);
        expect(
          formatSkyClockTime(nextGeyser.startUtc, const ReminderSettings()),
          '12:05 PM',
        );
      },
    );
  });
}
