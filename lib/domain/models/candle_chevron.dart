/// Computed Daily Light chevron & forged candle progress.
class ChevronStatus {
  const ChevronStatus({
    required this.totalWax,
    required this.forgedCandles,
    required this.chevronsRemaining,
    required this.waxIntoCurrentCandle,
    required this.waxForNextCandle,
    required this.totalWaxFor20Candles,
  });

  final int totalWax;
  final int forgedCandles;

  /// 3, 2, 1, or 0 (gray candle meter).
  final int chevronsRemaining;
  final int waxIntoCurrentCandle;
  final int waxForNextCandle;
  final int totalWaxFor20Candles;

  double get progressToNextCandle =>
      waxForNextCandle == 0 ? 1.0 : (waxIntoCurrentCandle / waxForNextCandle).clamp(0.0, 1.0);

  int get waxRemainingForNextCandle =>
      (waxForNextCandle - waxIntoCurrentCandle).clamp(0, waxForNextCandle);

  String get chevronLabel => switch (chevronsRemaining) {
        3 => '3 Chevrons (Fastest)',
        2 => '2 Chevrons (Fast)',
        1 => '1 Chevron (Moderate)',
        _ => 'Gray Candle (Slow)',
      };
}

/// Quick wax activity preset used in the Candle Calculator.
class WaxActivityPreset {
  const WaxActivityPreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.waxAmount,
    required this.maxDailyCount,
  });

  final String id;
  final String title;
  final String subtitle;
  final int waxAmount;
  final int maxDailyCount;
}

/// Result of solving how much more wax is needed for a daily candle goal.
class CandleTargetResult {
  const CandleTargetResult({
    required this.targetCandles,
    required this.currentWax,
    required this.requiredTotalWax,
    required this.additionalWaxNeeded,
    required this.suggestions,
  });

  final int targetCandles;
  final int currentWax;
  final int requiredTotalWax;
  final int additionalWaxNeeded;
  final List<String> suggestions;

  bool get isAlreadyReached => additionalWaxNeeded <= 0;
}
