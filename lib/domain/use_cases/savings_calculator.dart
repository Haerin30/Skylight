import 'package:skylight/domain/models/planner_models.dart';

/// Computes affordability and farming timelines for Sky cosmetic & TS wishlists.
class SavingsCalculator {
  const SavingsCalculator();

  AffordabilityForecast evaluate({
    required CurrencyWallet wallet,
    required List<WishlistItem> items,
    required DateTime nowUtc,
  }) {
    final activeItems = items.where((i) => !i.isPurchased).toList();

    var totalCandles = 0;
    var totalHearts = 0;
    var totalAscended = 0;
    var totalSeasonal = 0;
    DateTime? earliestDeadline;

    for (final item in activeItems) {
      totalCandles += item.candlesCost;
      totalHearts += item.heartsCost;
      totalAscended += item.ascendedCost;
      totalSeasonal += item.seasonalCost;

      final d = item.deadlineUtc;
      if (d != null &&
          (earliestDeadline == null || d.isBefore(earliestDeadline))) {
        earliestDeadline = d;
      }
    }

    final missingCandles = (totalCandles - wallet.candles).clamp(
      0,
      totalCandles,
    );
    final missingHearts = (totalHearts - wallet.hearts).clamp(0, totalHearts);
    final missingAscended = (totalAscended - wallet.ascendedCandles).clamp(
      0,
      totalAscended,
    );
    final missingSeasonal = (totalSeasonal - wallet.seasonalCandles).clamp(
      0,
      totalSeasonal,
    );

    final dailyRate = wallet.dailyCandleRate.clamp(1, 25);
    final daysToFarm = missingCandles == 0
        ? 0
        : (missingCandles / dailyRate).ceil();

    double? requiredDaily;
    AffordabilityStatus status;
    String summary;

    final allCovered =
        missingCandles == 0 &&
        missingHearts == 0 &&
        missingAscended == 0 &&
        missingSeasonal == 0;

    if (activeItems.isEmpty) {
      status = AffordabilityStatus.affordable;
      summary = 'Add cosmetics or Traveling Spirit items to plan your savings.';
    } else if (allCovered) {
      status = AffordabilityStatus.affordable;
      summary = 'You already have enough currency for every active item!';
    } else if (earliestDeadline != null && missingCandles > 0) {
      final remainingHours = earliestDeadline
          .difference(nowUtc.toUtc())
          .inHours;
      final remainingDays = remainingHours <= 0
          ? 1
          : (remainingHours / 24).ceil();
      requiredDaily = missingCandles / remainingDays;

      if (requiredDaily <= dailyRate) {
        status = AffordabilityStatus.onTrack;
        summary =
            'On track — $daysToFarm day${daysToFarm == 1 ? '' : 's'} at $dailyRate/day '
            '(need ${requiredDaily.toStringAsFixed(1)}/day before deadline).';
      } else if (requiredDaily <= 20.0) {
        status = AffordabilityStatus.tight;
        summary =
            'Tight — increase to ~${requiredDaily.ceil()} candles/day '
            'for $remainingDays day${remainingDays == 1 ? '' : 's'} to make it.';
      } else {
        status = AffordabilityStatus.short;
        summary =
            'Short by $missingCandles candles (would need '
            '${requiredDaily.toStringAsFixed(1)}/day, above 20/day soft cap).';
      }
    } else if (missingCandles > 0) {
      status = AffordabilityStatus.onTrack;
      summary =
          'Need $missingCandles more candles (~$daysToFarm day${daysToFarm == 1 ? '' : 's'} at $dailyRate/day).';
    } else {
      status = AffordabilityStatus.tight;
      summary = 'Candles covered! Still saving Hearts / AC / Seasonal candles.';
    }

    return AffordabilityForecast(
      totalCandlesCost: totalCandles,
      totalHeartsCost: totalHearts,
      totalAscendedCost: totalAscended,
      totalSeasonalCost: totalSeasonal,
      missingCandles: missingCandles,
      missingHearts: missingHearts,
      missingAscended: missingAscended,
      missingSeasonal: missingSeasonal,
      daysToFarmCandles: daysToFarm,
      earliestDeadlineUtc: earliestDeadline,
      requiredDailyCandlesForDeadline: requiredDaily,
      status: status,
      summary: summary,
    );
  }
}
