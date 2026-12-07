import 'dart:convert';

import 'package:skylight/domain/models/planner_models.dart';
import 'package:skylight/domain/models/sky_realm.dart';

/// Top-level JSON parser suitable for `compute()` background isolates.
LiveEventsCatalog parseLiveEventsCatalog(String rawJson) {
  final decoded = jsonDecode(rawJson);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException(
      'Live events manifest root must be a JSON object.',
    );
  }
  return LiveEventsCatalog.fromJson(decoded);
}

/// Active or upcoming Sky: COTL Season metadata.
class SkySeasonInfo {
  const SkySeasonInfo({
    required this.id,
    required this.name,
    required this.tagline,
    required this.startUtc,
    required this.endUtc,
    required this.estimatedTotalSeasonalCandles,
  });

  final String id;
  final String name;
  final String tagline;
  final DateTime startUtc;
  final DateTime endUtc;
  final int estimatedTotalSeasonalCandles;

  bool isActiveAt(DateTime nowUtc) =>
      !nowUtc.isBefore(startUtc) && nowUtc.isBefore(endUtc);

  bool isUpcomingAt(DateTime nowUtc) => nowUtc.isBefore(startUtc);

  double progressAt(DateTime nowUtc) {
    final totalSeconds = endUtc.difference(startUtc).inSeconds;
    if (totalSeconds <= 0) return 1.0;
    final elapsed = nowUtc.difference(startUtc).inSeconds;
    return (elapsed / totalSeconds).clamp(0.0, 1.0);
  }

  Duration timeRemainingAt(DateTime nowUtc) {
    final target = isUpcomingAt(nowUtc) ? startUtc : endUtc;
    final diff = target.difference(nowUtc);
    return diff.isNegative ? Duration.zero : diff;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'tagline': tagline,
    'startUtc': startUtc.toIso8601String(),
    'endUtc': endUtc.toIso8601String(),
    'estimatedTotalSeasonalCandles': estimatedTotalSeasonalCandles,
  };

  factory SkySeasonInfo.fromJson(Map<String, dynamic> json) {
    return SkySeasonInfo(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unknown Season',
      tagline: json['tagline'] as String? ?? '',
      startUtc: DateTime.parse(json['startUtc'] as String).toUtc(),
      endUtc: DateTime.parse(json['endUtc'] as String).toUtc(),
      estimatedTotalSeasonalCandles:
          (json['estimatedTotalSeasonalCandles'] as num?)?.toInt() ?? 380,
    );
  }
}

/// Special recurring Sky celebration ("Days of Feast", "Days of Bloom", etc.).
class DaysOfEventInfo {
  const DaysOfEventInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.startUtc,
    required this.endUtc,
    required this.eventCurrency,
    required this.dailyTicketNote,
  });

  final String id;
  final String name;
  final String description;
  final DateTime startUtc;
  final DateTime endUtc;
  final String eventCurrency;
  final String dailyTicketNote;

  bool isActiveAt(DateTime nowUtc) =>
      !nowUtc.isBefore(startUtc) && nowUtc.isBefore(endUtc);

  bool isUpcomingAt(DateTime nowUtc) => nowUtc.isBefore(startUtc);

  bool hasEndedAt(DateTime nowUtc) => !nowUtc.isBefore(endUtc);

  Duration timeUntilMilestone(DateTime nowUtc) {
    final target = isUpcomingAt(nowUtc) ? startUtc : endUtc;
    final diff = target.difference(nowUtc);
    return diff.isNegative ? Duration.zero : diff;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'startUtc': startUtc.toIso8601String(),
    'endUtc': endUtc.toIso8601String(),
    'eventCurrency': eventCurrency,
    'dailyTicketNote': dailyTicketNote,
  };

  factory DaysOfEventInfo.fromJson(Map<String, dynamic> json) {
    return DaysOfEventInfo(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Special Event',
      description: json['description'] as String? ?? '',
      startUtc: DateTime.parse(json['startUtc'] as String).toUtc(),
      endUtc: DateTime.parse(json['endUtc'] as String).toUtc(),
      eventCurrency: json['eventCurrency'] as String? ?? 'Event Tickets',
      dailyTicketNote: json['dailyTicketNote'] as String? ?? '',
    );
  }
}

/// Individual cosmetic or unlock node in a Traveling Spirit friendship tree.
class TravelingSpiritNode {
  const TravelingSpiritNode({
    required this.id,
    required this.title,
    this.candlesCost = 0,
    this.heartsCost = 0,
    this.ascendedCost = 0,
    this.isWingBuff = false,
  });

  final String id;
  final String title;
  final int candlesCost;
  final int heartsCost;
  final int ascendedCost;
  final bool isWingBuff;

  WishlistItem toWishlistItem({
    required String spiritName,
    DateTime? deadlineUtc,
  }) {
    return WishlistItem(
      id: 'ts_${spiritName.toLowerCase().replaceAll(' ', '_')}_$id',
      title: '$spiritName — $title',
      category: 'Traveling Spirit',
      candlesCost: candlesCost,
      heartsCost: heartsCost,
      ascendedCost: ascendedCost,
      deadlineUtc: deadlineUtc,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'candlesCost': candlesCost,
    'heartsCost': heartsCost,
    'ascendedCost': ascendedCost,
    'isWingBuff': isWingBuff,
  };

  factory TravelingSpiritNode.fromJson(Map<String, dynamic> json) {
    return TravelingSpiritNode(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Node',
      candlesCost: (json['candlesCost'] as num?)?.toInt() ?? 0,
      heartsCost: (json['heartsCost'] as num?)?.toInt() ?? 0,
      ascendedCost: (json['ascendedCost'] as num?)?.toInt() ?? 0,
      isWingBuff: json['isWingBuff'] as bool? ?? false,
    );
  }
}

/// Complete Traveling Spirit cosmetic tree preset importable into the Planner.
class TravelingSpiritPreset {
  const TravelingSpiritPreset({
    required this.id,
    required this.spiritName,
    required this.seasonOrigin,
    required this.realm,
    required this.nodes,
    this.visitStartUtc,
    this.visitEndUtc,
    this.isFeatured = false,
  });

  final String id;
  final String spiritName;
  final String seasonOrigin;
  final SkyRealm realm;
  final List<TravelingSpiritNode> nodes;
  final DateTime? visitStartUtc;
  final DateTime? visitEndUtc;
  final bool isFeatured;

  int get totalCandles => nodes.fold(0, (sum, n) => sum + n.candlesCost);
  int get totalHearts => nodes.fold(0, (sum, n) => sum + n.heartsCost);
  int get totalAscended => nodes.fold(0, (sum, n) => sum + n.ascendedCost);

  bool isActiveAt(DateTime nowUtc) {
    if (visitStartUtc == null || visitEndUtc == null) return false;
    return !nowUtc.isBefore(visitStartUtc!) && nowUtc.isBefore(visitEndUtc!);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'spiritName': spiritName,
    'seasonOrigin': seasonOrigin,
    'realm': realm.name,
    'visitStartUtc': visitStartUtc?.toIso8601String(),
    'visitEndUtc': visitEndUtc?.toIso8601String(),
    'isFeatured': isFeatured,
    'nodes': nodes.map((n) => n.toJson()).toList(),
  };

  factory TravelingSpiritPreset.fromJson(Map<String, dynamic> json) {
    final realmName = json['realm'] as String? ?? '';
    final matchedRealm = SkyRealm.values.firstWhere(
      (r) =>
          r.name.toLowerCase() == realmName.toLowerCase() ||
          r.shortName.toLowerCase() == realmName.toLowerCase(),
      orElse: () => SkyRealm.valleyOfTriumph,
    );
    final rawNodes = (json['nodes'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TravelingSpiritNode.fromJson)
        .toList();
    final startStr = json['visitStartUtc'] as String?;
    final endStr = json['visitEndUtc'] as String?;

    return TravelingSpiritPreset(
      id: json['id'] as String? ?? '',
      spiritName: json['spiritName'] as String? ?? 'Traveling Spirit',
      seasonOrigin: json['seasonOrigin'] as String? ?? '',
      realm: matchedRealm,
      nodes: rawNodes,
      visitStartUtc: startStr != null
          ? DateTime.tryParse(startStr)?.toUtc()
          : null,
      visitEndUtc: endStr != null ? DateTime.tryParse(endStr)?.toUtc() : null,
      isFeatured: json['isFeatured'] as bool? ?? false,
    );
  }
}

/// Complete live-service events manifest (bundled offline + optional remote JSON sync).
class LiveEventsCatalog {
  const LiveEventsCatalog({
    required this.schemaVersion,
    required this.updatedAtUtc,
    required this.seasons,
    required this.daysOfEvents,
    required this.travelingSpiritPresets,
  });

  final int schemaVersion;
  final DateTime updatedAtUtc;
  final List<SkySeasonInfo> seasons;
  final List<DaysOfEventInfo> daysOfEvents;
  final List<TravelingSpiritPreset> travelingSpiritPresets;

  SkySeasonInfo? activeSeasonAt(DateTime nowUtc) {
    for (final s in seasons) {
      if (s.isActiveAt(nowUtc)) return s;
    }
    return null;
  }

  SkySeasonInfo? nextUpcomingSeasonAt(DateTime nowUtc) {
    final upcoming = seasons.where((s) => s.isUpcomingAt(nowUtc)).toList()
      ..sort((a, b) => a.startUtc.compareTo(b.startUtc));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  List<DaysOfEventInfo> activeAndUpcomingDaysOf(DateTime nowUtc) {
    final relevant = daysOfEvents.where((e) => !e.hasEndedAt(nowUtc)).toList()
      ..sort((a, b) => a.startUtc.compareTo(b.startUtc));
    return relevant;
  }

  TravelingSpiritPreset? get featuredSpirit {
    for (final sp in travelingSpiritPresets) {
      if (sp.isFeatured) return sp;
    }
    return travelingSpiritPresets.isEmpty ? null : travelingSpiritPresets.first;
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'updatedAtUtc': updatedAtUtc.toIso8601String(),
    'seasons': seasons.map((s) => s.toJson()).toList(),
    'daysOfEvents': daysOfEvents.map((e) => e.toJson()).toList(),
    'travelingSpiritPresets': travelingSpiritPresets
        .map((p) => p.toJson())
        .toList(),
  };

  factory LiveEventsCatalog.fromJson(Map<String, dynamic> json) {
    final seasons = (json['seasons'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SkySeasonInfo.fromJson)
        .toList();
    final daysOf = (json['daysOfEvents'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(DaysOfEventInfo.fromJson)
        .toList();
    final spirits =
        (json['travelingSpiritPresets'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(TravelingSpiritPreset.fromJson)
            .toList();
    final updatedStr = json['updatedAtUtc'] as String?;

    return LiveEventsCatalog(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      updatedAtUtc:
          (updatedStr != null
              ? DateTime.tryParse(updatedStr)?.toUtc()
              : null) ??
          DateTime.utc(2026, 12, 1),
      seasons: seasons,
      daysOfEvents: daysOf,
      travelingSpiritPresets: spirits,
    );
  }
}
