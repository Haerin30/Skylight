import 'package:skylight/domain/models/candle_chevron.dart';

/// Exact Sky: COTL Daily Light chevron & wax-to-candle calculator.
class ChevronCalculator {
  const ChevronCalculator();

  /// Exact Pieces of Light (wax) needed for candles #1 through #20.
  static const List<int> waxPerCandleTable = [
    // 3 Chevrons (Candles 1–5): 94 wax each (cumulative 470)
    94, 94, 94, 94, 94,
    // 2 Chevrons (Candles 6–10): 139 wax each (cumulative 1,165)
    139, 139, 139, 139, 139,
    // 1 Chevron (Candles 11–15): 178 wax each (cumulative 2,055)
    178, 178, 178, 178, 178,
    // 0 Chevrons / Gray Meter (Candles 16–20): cumulative 4,195
    213, 213, 238, 488, 988,
  ];

  /// Soft-cap incremental wax cost past 20 candles.
  static const int post20WaxPerCandle = 1500;

  /// Cumulative wax needed to hit the standard 20-candle daily soft cap.
  static const int totalWaxFor20Candles = 4195;

  /// Preset wax sources players commonly combine during a daily candle run.
  static const List<WaxActivityPreset> presets = [
    WaxActivityPreset(
      id: 'geyser',
      title: 'Polluted Geyser',
      subtitle: '~250 wax per 10-min visit (max 4/day)',
      waxAmount: 250,
      maxDailyCount: 4,
    ),
    WaxActivityPreset(
      id: 'grandma',
      title: "Grandma's Dinner",
      subtitle: '~500 wax per 10-min visit (max 2/day)',
      waxAmount: 500,
      maxDailyCount: 2,
    ),
    WaxActivityPreset(
      id: 'turtle',
      title: 'Sunset Turtle',
      subtitle: '~350 wax (clams + shell darkness, 1/day)',
      waxAmount: 350,
      maxDailyCount: 1,
    ),
    WaxActivityPreset(
      id: 'treasure_cakes',
      title: 'Realm Treasure Cakes (4×)',
      subtitle: '~200 wax from the 4 daily boosted cakes',
      waxAmount: 200,
      maxDailyCount: 1,
    ),
    WaxActivityPreset(
      id: 'black_shard',
      title: 'Black Shard',
      subtitle: '~200 wax reward on Black Shard days',
      waxAmount: 200,
      maxDailyCount: 1,
    ),
    WaxActivityPreset(
      id: 'full_realm',
      title: 'Full Realm Run',
      subtitle: '~650 wax average per major realm',
      waxAmount: 650,
      maxDailyCount: 5,
    ),
    WaxActivityPreset(
      id: 'trials',
      title: 'Prophecy Trials (4×)',
      subtitle: '~500 wax across Water, Earth, Air & Fire',
      waxAmount: 500,
      maxDailyCount: 1,
    ),
  ];

  /// Cumulative wax needed to forge [candles] starting from 0 today.
  int waxRequiredForCandles(int candles) {
    if (candles <= 0) return 0;
    if (candles <= waxPerCandleTable.length) {
      var sum = 0;
      for (var i = 0; i < candles; i++) {
        sum += waxPerCandleTable[i];
      }
      return sum;
    }
    final extra = candles - waxPerCandleTable.length;
    return totalWaxFor20Candles + (extra * post20WaxPerCandle);
  }

  /// Computes forged candles, remaining chevrons, and progress to the next candle
  /// from [totalWax] collected today.
  ChevronStatus statusFromWax(int totalWax) {
    final safeWax = totalWax < 0 ? 0 : totalWax;
    var remaining = safeWax;
    var forged = 0;

    for (final cost in waxPerCandleTable) {
      if (remaining >= cost) {
        remaining -= cost;
        forged += 1;
      } else {
        return ChevronStatus(
          totalWax: safeWax,
          forgedCandles: forged,
          chevronsRemaining: chevronsForForgedCandles(forged),
          waxIntoCurrentCandle: remaining,
          waxForNextCandle: cost,
          totalWaxFor20Candles: totalWaxFor20Candles,
        );
      }
    }

    // Past 20 candles.
    final extraCandles = remaining ~/ post20WaxPerCandle;
    final leftover = remaining % post20WaxPerCandle;
    return ChevronStatus(
      totalWax: safeWax,
      forgedCandles: forged + extraCandles,
      chevronsRemaining: 0,
      waxIntoCurrentCandle: leftover,
      waxForNextCandle: post20WaxPerCandle,
      totalWaxFor20Candles: totalWaxFor20Candles,
    );
  }

  /// Returns how many chevrons remain (3, 2, 1, or 0) given [forgedCandles].
  int chevronsForForgedCandles(int forgedCandles) {
    if (forgedCandles < 5) return 3;
    if (forgedCandles < 10) return 2;
    if (forgedCandles < 15) return 1;
    return 0;
  }

  /// Computes total wax from starting forged candles plus selected [presetCounts].
  int simulateTotalWax({
    required int startingCandles,
    required Map<String, int> presetCounts,
  }) {
    var wax = waxRequiredForCandles(startingCandles);
    for (final preset in presets) {
      final count = (presetCounts[preset.id] ?? 0).clamp(
        0,
        preset.maxDailyCount,
      );
      wax += count * preset.waxAmount;
    }
    return wax;
  }

  /// Solves how much extra wax is needed from [currentWax] to hit [targetCandles].
  CandleTargetResult solveTarget({
    required int currentWax,
    required int targetCandles,
  }) {
    final requiredTotal = waxRequiredForCandles(targetCandles);
    final needed = (requiredTotal - currentWax).clamp(0, requiredTotal);
    final suggestions = <String>[];

    if (needed > 0) {
      var left = needed;
      final grandmaRuns = (left ~/ 500).clamp(0, 2);
      if (grandmaRuns > 0) {
        suggestions.add(
          "Grandma's Dinner ×$grandmaRuns (~${grandmaRuns * 500} wax)",
        );
        left -= grandmaRuns * 500;
      }
      if (left >= 250) {
        final geyserRuns = ((left / 250).ceil()).clamp(0, 4);
        if (geyserRuns > 0) {
          suggestions.add(
            'Polluted Geyser ×$geyserRuns (~${geyserRuns * 250} wax)',
          );
          left -= geyserRuns * 250;
        }
      }
      if (left > 0) {
        suggestions.add(
          'Sunset Turtle + Treasure Cakes (~$left wax remaining)',
        );
      }
    }

    return CandleTargetResult(
      targetCandles: targetCandles,
      currentWax: currentWax,
      requiredTotalWax: requiredTotal,
      additionalWaxNeeded: needed,
      suggestions: suggestions,
    );
  }
}
