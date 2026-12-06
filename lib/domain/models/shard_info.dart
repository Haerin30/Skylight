import 'package:skylight/domain/models/sky_realm.dart';

/// Color / intensity of a Shard Eruption.
enum ShardColor {
  black(
    label: 'Black Shard',
    shortLabel: 'Black',
    rewardType: 'Regular Wax (~4 Candles)',
    difficultyNote: 'Safe solo — burn dark plants around the crystal.',
  ),
  red(
    label: 'Red Shard',
    shortLabel: 'Red',
    rewardType: 'Ascended Candles + Memory WL',
    difficultyNote: 'Hazardous — watch for shard crabs and red crystals.',
  );

  const ShardColor({
    required this.label,
    required this.shortLabel,
    required this.rewardType,
    required this.difficultyNote,
  });

  final String label;
  final String shortLabel;
  final String rewardType;
  final String difficultyNote;
}

/// A single active eruption window during a shard day.
class ShardWindow {
  const ShardWindow({
    required this.tremorStartUtc,
    required this.landUtc,
    required this.endUtc,
  });

  final DateTime tremorStartUtc;
  final DateTime landUtc;
  final DateTime endUtc;

  bool isActiveAt(DateTime nowUtc) =>
      !nowUtc.isBefore(landUtc) && nowUtc.isBefore(endUtc);

  bool isTremorAt(DateTime nowUtc) =>
      !nowUtc.isBefore(tremorStartUtc) && nowUtc.isBefore(landUtc);

  bool isUpcomingAt(DateTime nowUtc) => nowUtc.isBefore(landUtc);

  bool hasEndedAt(DateTime nowUtc) => !nowUtc.isBefore(endUtc);
}

/// Deterministic Shard Eruption forecast for a single Pacific calendar day.
class ShardDayInfo {
  const ShardDayInfo({
    required this.pacificDate,
    required this.hasShard,
    this.color,
    this.realm,
    this.area,
    this.ascendedReward,
    this.windows = const [],
  });

  /// Pacific calendar date (midnight UTC placeholder representing Y-M-D in PT).
  final DateTime pacificDate;
  final bool hasShard;
  final ShardColor? color;
  final SkyRealm? realm;
  final String? area;

  /// Approximate Ascended Candle yield for Red shards (2.0 – 3.5), null for Black.
  final double? ascendedReward;
  final List<ShardWindow> windows;

  String get rewardLabel {
    if (!hasShard || color == null) return 'No Shard Today';
    if (color == ShardColor.black) return '~4 Regular Candle Wax';
    final ac = ascendedReward ?? 2.5;
    return '${ac.toStringAsFixed(1)} Ascended Candles';
  }

  ShardWindow? activeWindowAt(DateTime nowUtc) {
    for (final w in windows) {
      if (w.isActiveAt(nowUtc)) return w;
    }
    return null;
  }

  ShardWindow? nextWindowAt(DateTime nowUtc) {
    for (final w in windows) {
      if (w.isUpcomingAt(nowUtc)) return w;
    }
    return null;
  }
}
