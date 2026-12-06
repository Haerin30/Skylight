import 'package:skylight/domain/models/shard_info.dart';
import 'package:skylight/domain/models/sky_realm.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';

class _ShardGroupSpec {
  const _ShardGroupSpec({
    required this.color,
    required this.noShardWeekdays,
    required this.firstOffsetMinutes,
    required this.intervalHours,
    required this.windowCount,
    required this.durationMinutes,
    required this.areaByRealm,
    required this.acByRealm,
  });

  final ShardColor color;
  final Set<int> noShardWeekdays;
  final int firstOffsetMinutes;
  final int intervalHours;
  final int windowCount;
  final int durationMinutes;
  final Map<SkyRealm, String> areaByRealm;
  final Map<SkyRealm, double> acByRealm;
}

/// Deterministic Sky: COTL Shard Eruption schedule engine.
///
/// Maps any Pacific calendar date to its realm (`day % 5`), color (Black vs Red),
/// weekday rest rule, sub-area, reward yield, tremor time (`-8m 40s`), and
/// active eruption windows.
class ShardEruptionEngine {
  const ShardEruptionEngine();

  static const Duration tremorLead = Duration(minutes: 8, seconds: 40);

  static const _blackGroupA = _ShardGroupSpec(
    color: ShardColor.black,
    noShardWeekdays: {DateTime.monday, DateTime.tuesday},
    firstOffsetMinutes: 1 * 60 + 50,
    intervalHours: 8,
    windowCount: 3,
    durationMinutes: 4 * 60,
    areaByRealm: {
      SkyRealm.daylightPrairie: 'Butterfly Fields',
      SkyRealm.hiddenForest: 'Forest Brook',
      SkyRealm.valleyOfTriumph: 'Ice Rink',
      SkyRealm.goldenWasteland: 'Broken Temple',
      SkyRealm.vaultOfKnowledge: 'Starlight Desert',
    },
    acByRealm: {},
  );

  static const _blackGroupB = _ShardGroupSpec(
    color: ShardColor.black,
    noShardWeekdays: {DateTime.tuesday, DateTime.wednesday},
    firstOffsetMinutes: 2 * 60 + 10,
    intervalHours: 8,
    windowCount: 3,
    durationMinutes: 4 * 60,
    areaByRealm: {
      SkyRealm.daylightPrairie: 'Village Islands',
      SkyRealm.hiddenForest: 'Boneyard',
      SkyRealm.valleyOfTriumph: 'Ice Rink',
      SkyRealm.goldenWasteland: 'Battlefield',
      SkyRealm.vaultOfKnowledge: 'Starlight Desert',
    },
    acByRealm: {},
  );

  static const _redGroupA = _ShardGroupSpec(
    color: ShardColor.red,
    noShardWeekdays: {DateTime.wednesday, DateTime.thursday},
    firstOffsetMinutes: 7 * 60 + 40,
    intervalHours: 6,
    windowCount: 3,
    durationMinutes: 4 * 60,
    areaByRealm: {
      SkyRealm.daylightPrairie: 'Prairie Caves',
      SkyRealm.hiddenForest: 'Elevated Clearing',
      SkyRealm.valleyOfTriumph: 'Village of Dreams',
      SkyRealm.goldenWasteland: 'Graveyard',
      SkyRealm.vaultOfKnowledge: 'Jellyfish Cove',
    },
    acByRealm: {
      SkyRealm.daylightPrairie: 2.0,
      SkyRealm.hiddenForest: 2.5,
      SkyRealm.valleyOfTriumph: 2.5,
      SkyRealm.goldenWasteland: 2.0,
      SkyRealm.vaultOfKnowledge: 3.5,
    },
  );

  static const _redGroupB = _ShardGroupSpec(
    color: ShardColor.red,
    noShardWeekdays: {DateTime.thursday, DateTime.friday},
    firstOffsetMinutes: 2 * 60 + 20,
    intervalHours: 6,
    windowCount: 3,
    durationMinutes: 4 * 60,
    areaByRealm: {
      SkyRealm.daylightPrairie: 'Bird Nest',
      SkyRealm.hiddenForest: 'Treehouse',
      SkyRealm.valleyOfTriumph: 'Village of Dreams',
      SkyRealm.goldenWasteland: 'Crab Fields',
      SkyRealm.vaultOfKnowledge: 'Jellyfish Cove',
    },
    acByRealm: {
      SkyRealm.daylightPrairie: 2.5,
      SkyRealm.hiddenForest: 3.5,
      SkyRealm.valleyOfTriumph: 2.5,
      SkyRealm.goldenWasteland: 2.5,
      SkyRealm.vaultOfKnowledge: 3.5,
    },
  );

  static const _redGroupC = _ShardGroupSpec(
    color: ShardColor.red,
    noShardWeekdays: {DateTime.friday, DateTime.saturday},
    firstOffsetMinutes: 3 * 60 + 30,
    intervalHours: 6,
    windowCount: 3,
    durationMinutes: 4 * 60,
    areaByRealm: {
      SkyRealm.daylightPrairie: 'Sanctuary Islands',
      SkyRealm.hiddenForest: 'Forest End',
      SkyRealm.valleyOfTriumph: 'Hermit Valley',
      SkyRealm.goldenWasteland: 'Forgotten Ark',
      SkyRealm.vaultOfKnowledge: 'Jellyfish Cove',
    },
    acByRealm: {
      SkyRealm.daylightPrairie: 3.5,
      SkyRealm.hiddenForest: 2.5,
      SkyRealm.valleyOfTriumph: 3.5,
      SkyRealm.goldenWasteland: 3.5,
      SkyRealm.vaultOfKnowledge: 3.5,
    },
  );

  /// Computes Shard Eruption info for the Pacific calendar day containing [utcMoment].
  ShardDayInfo forUtcMoment(DateTime utcMoment) {
    final pt = SkyTime.toPacific(utcMoment);
    return forPacificDate(pt.year, pt.month, pt.day);
  }

  /// Computes Shard Eruption info for a specific Pacific date ([year], [month], [day]).
  ShardDayInfo forPacificDate(int year, int month, int day) {
    final midnightUtc = SkyTime.pacificToUtc(year, month, day);
    final ptMidnight = SkyTime.toPacific(midnightUtc);
    final pacificDate = DateTime.utc(year, month, day);

    final realm = _realmForDay(day);
    final spec = _specForDay(day);

    if (spec.noShardWeekdays.contains(ptMidnight.weekday)) {
      return ShardDayInfo(
        pacificDate: pacificDate,
        hasShard: false,
      );
    }

    final windows = <ShardWindow>[];
    for (var i = 0; i < spec.windowCount; i++) {
      final offsetMinutes = spec.firstOffsetMinutes + (i * spec.intervalHours * 60);
      final landUtc = midnightUtc.add(Duration(minutes: offsetMinutes));
      final tremorUtc = landUtc.subtract(tremorLead);
      final endUtc = landUtc.add(Duration(minutes: spec.durationMinutes));
      windows.add(
        ShardWindow(
          tremorStartUtc: tremorUtc,
          landUtc: landUtc,
          endUtc: endUtc,
        ),
      );
    }

    return ShardDayInfo(
      pacificDate: pacificDate,
      hasShard: true,
      color: spec.color,
      realm: realm,
      area: spec.areaByRealm[realm] ?? realm.name,
      ascendedReward: spec.acByRealm[realm],
      windows: windows,
    );
  }

  /// Returns a multi-day forecast starting on the Pacific day containing [fromUtc].
  List<ShardDayInfo> forecastDays(DateTime fromUtc, {int days = 7}) {
    final pt = SkyTime.toPacific(fromUtc);
    final startDate = DateTime.utc(pt.year, pt.month, pt.day);
    return List.generate(days, (index) {
      final target = startDate.add(Duration(days: index));
      return forPacificDate(target.year, target.month, target.day);
    });
  }

  SkyRealm _realmForDay(int dayOfMonth) {
    return switch (dayOfMonth % 5) {
      1 => SkyRealm.daylightPrairie,
      2 => SkyRealm.hiddenForest,
      3 => SkyRealm.valleyOfTriumph,
      4 => SkyRealm.goldenWasteland,
      _ => SkyRealm.vaultOfKnowledge,
    };
  }

  _ShardGroupSpec _specForDay(int dayOfMonth) {
    if (dayOfMonth.isEven) {
      return (dayOfMonth ~/ 2).isEven ? _blackGroupA : _blackGroupB;
    }
    return switch (dayOfMonth % 3) {
      1 => _redGroupA,
      2 => _redGroupB,
      _ => _redGroupC,
    };
  }
}
