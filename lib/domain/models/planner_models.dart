/// Currencies tracked in the SkyLight savings planner.
enum SkyCurrency {
  candles('Candles'),
  hearts('Hearts'),
  ascendedCandles('Ascended'),
  seasonalCandles('Seasonal');

  const SkyCurrency(this.label);
  final String label;
}

/// Player's current currency balances and average daily candle farming rate.
class CurrencyWallet {
  const CurrencyWallet({
    this.candles = 0,
    this.hearts = 0,
    this.ascendedCandles = 0,
    this.seasonalCandles = 0,
    this.dailyCandleRate = 15,
  });

  final int candles;
  final int hearts;
  final int ascendedCandles;
  final int seasonalCandles;
  final int dailyCandleRate;

  CurrencyWallet copyWith({
    int? candles,
    int? hearts,
    int? ascendedCandles,
    int? seasonalCandles,
    int? dailyCandleRate,
  }) {
    return CurrencyWallet(
      candles: candles ?? this.candles,
      hearts: hearts ?? this.hearts,
      ascendedCandles: ascendedCandles ?? this.ascendedCandles,
      seasonalCandles: seasonalCandles ?? this.seasonalCandles,
      dailyCandleRate: dailyCandleRate ?? this.dailyCandleRate,
    );
  }

  Map<String, dynamic> toJson() => {
        'candles': candles,
        'hearts': hearts,
        'ascendedCandles': ascendedCandles,
        'seasonalCandles': seasonalCandles,
        'dailyCandleRate': dailyCandleRate,
      };

  factory CurrencyWallet.fromJson(Map<String, dynamic> json) {
    return CurrencyWallet(
      candles: (json['candles'] as num?)?.toInt() ?? 0,
      hearts: (json['hearts'] as num?)?.toInt() ?? 0,
      ascendedCandles: (json['ascendedCandles'] as num?)?.toInt() ?? 0,
      seasonalCandles: (json['seasonalCandles'] as num?)?.toInt() ?? 0,
      dailyCandleRate: (json['dailyCandleRate'] as num?)?.toInt() ?? 15,
    );
  }
}

/// A cosmetic or Traveling Spirit item the player is saving for.
class WishlistItem {
  const WishlistItem({
    required this.id,
    required this.title,
    required this.category,
    this.candlesCost = 0,
    this.heartsCost = 0,
    this.ascendedCost = 0,
    this.seasonalCost = 0,
    this.deadlineUtc,
    this.isPurchased = false,
  });

  final String id;
  final String title;
  final String category;
  final int candlesCost;
  final int heartsCost;
  final int ascendedCost;
  final int seasonalCost;
  final DateTime? deadlineUtc;
  final bool isPurchased;

  WishlistItem copyWith({
    String? id,
    String? title,
    String? category,
    int? candlesCost,
    int? heartsCost,
    int? ascendedCost,
    int? seasonalCost,
    DateTime? deadlineUtc,
    bool clearDeadline = false,
    bool? isPurchased,
  }) {
    return WishlistItem(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      candlesCost: candlesCost ?? this.candlesCost,
      heartsCost: heartsCost ?? this.heartsCost,
      ascendedCost: ascendedCost ?? this.ascendedCost,
      seasonalCost: seasonalCost ?? this.seasonalCost,
      deadlineUtc: clearDeadline ? null : (deadlineUtc ?? this.deadlineUtc),
      isPurchased: isPurchased ?? this.isPurchased,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'candlesCost': candlesCost,
        'heartsCost': heartsCost,
        'ascendedCost': ascendedCost,
        'seasonalCost': seasonalCost,
        'deadlineUtc': deadlineUtc?.toIso8601String(),
        'isPurchased': isPurchased,
      };

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    final deadlineStr = json['deadlineUtc'] as String?;
    return WishlistItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled',
      category: json['category'] as String? ?? 'Cosmetic',
      candlesCost: (json['candlesCost'] as num?)?.toInt() ?? 0,
      heartsCost: (json['heartsCost'] as num?)?.toInt() ?? 0,
      ascendedCost: (json['ascendedCost'] as num?)?.toInt() ?? 0,
      seasonalCost: (json['seasonalCost'] as num?)?.toInt() ?? 0,
      deadlineUtc: deadlineStr != null ? DateTime.tryParse(deadlineStr)?.toUtc() : null,
      isPurchased: json['isPurchased'] as bool? ?? false,
    );
  }
}

/// High-level affordability status for the player's active wishlist.
enum AffordabilityStatus {
  affordable,
  onTrack,
  tight,
  short,
}

/// Computed summary of whether the player can afford their unpurchased wishlist.
class AffordabilityForecast {
  const AffordabilityForecast({
    required this.totalCandlesCost,
    required this.totalHeartsCost,
    required this.totalAscendedCost,
    required this.totalSeasonalCost,
    required this.missingCandles,
    required this.missingHearts,
    required this.missingAscended,
    required this.missingSeasonal,
    required this.daysToFarmCandles,
    required this.earliestDeadlineUtc,
    required this.requiredDailyCandlesForDeadline,
    required this.status,
    required this.summary,
  });

  final int totalCandlesCost;
  final int totalHeartsCost;
  final int totalAscendedCost;
  final int totalSeasonalCost;
  final int missingCandles;
  final int missingHearts;
  final int missingAscended;
  final int missingSeasonal;
  final int daysToFarmCandles;
  final DateTime? earliestDeadlineUtc;
  final double? requiredDailyCandlesForDeadline;
  final AffordabilityStatus status;
  final String summary;
}
