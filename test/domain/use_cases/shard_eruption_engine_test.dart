import 'package:flutter_test/flutter_test.dart';
import 'package:skylight/domain/models/shard_info.dart';
import 'package:skylight/domain/models/sky_realm.dart';
import 'package:skylight/domain/use_cases/shard_eruption_engine.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';

void main() {
  setUpAll(SkyTime.ensureInitialized);

  group('ShardEruptionEngine', () {
    const engine = ShardEruptionEngine();

    test('maps day of month mod 5 to the 5 main realms when active', () {
      // Pick Sunday Dec 6, 2026 (day 6 -> 6 % 5 == 1 -> Daylight Prairie, even -> Black)
      final day6 = engine.forPacificDate(2026, 12, 6);
      expect(day6.hasShard, isTrue);
      expect(day6.realm, SkyRealm.daylightPrairie);
      expect(day6.color, ShardColor.black);
      expect(day6.windows.length, 3);

      // Tremor occurs exactly 8m 40s before landing
      final first = day6.windows.first;
      expect(
        first.landUtc.difference(first.tremorStartUtc),
        const Duration(minutes: 8, seconds: 40),
      );
    });

    test('produces Red Shard with Ascended Candle yield on active odd day', () {
      // Monday Dec 7, 2026 (day 7 -> 7 % 5 == 2 -> Hidden Forest, 7 % 3 == 1 -> Red A skips Wed/Thu)
      final day7 = engine.forPacificDate(2026, 12, 7);
      expect(day7.hasShard, isTrue);
      expect(day7.color, ShardColor.red);
      expect(day7.realm, SkyRealm.hiddenForest);
      expect(day7.ascendedReward, isNotNull);
      expect(day7.ascendedReward!, greaterThanOrEqualTo(2.0));
    });

    test('respects no-shard weekday rest rules', () {
      // Tuesday Dec 8, 2026 (day 8 -> Black A, skips Mon/Tue)
      final day8 = engine.forPacificDate(2026, 12, 8);
      expect(day8.hasShard, isFalse);
      expect(day8.windows, isEmpty);
    });

    test('generates a 7-day contiguous forecast', () {
      final startUtc = SkyTime.pacificToUtc(2026, 12, 7, 10, 0);
      final forecast = engine.forecastDays(startUtc, days: 7);
      expect(forecast.length, 7);
      expect(forecast.first.pacificDate, DateTime.utc(2026, 12, 7));
      expect(forecast.last.pacificDate, DateTime.utc(2026, 12, 13));
    });
  });
}
