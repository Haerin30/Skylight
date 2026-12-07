import 'package:skylight/domain/models/sky_realm.dart';

/// Recurring timed Social Light / wax events in Sky: COTL.
enum WaxEventType {
  geyser(
    id: 'geyser',
    title: 'Polluted Geyser',
    shortTitle: 'Geyser',
    realm: SkyRealm.daylightPrairie,
    area: 'Sanctuary Islands',
    durationMinutes: 10,
    dailyCapVisits: 4,
    estimatedWaxPerVisit: 250,
    dailyCapWax: 1000,
    scheduleSummary: 'Every 2 hours at :05 (10 min)',
    tip: 'Burn dark sea urchins erupting from the geyser. Max ~1,000 wax/day (~4 visits).',
  ),
  grandma(
    id: 'grandma',
    title: "Grandma's Dinner",
    shortTitle: 'Grandma',
    realm: SkyRealm.hiddenForest,
    area: 'Elevated Clearing',
    durationMinutes: 10,
    dailyCapVisits: 2,
    estimatedWaxPerVisit: 500,
    dailyCapWax: 1000,
    scheduleSummary: 'Every 2 hours at :35 (10 min)',
    tip: 'Burn buns at the table. Shares a 1,000 wax daily pool with the Turtle trail (~2 visits).',
  ),
  turtle(
    id: 'turtle',
    title: 'Sunset Turtle',
    shortTitle: 'Turtle',
    realm: SkyRealm.daylightPrairie,
    area: 'Sanctuary Islands',
    durationMinutes: 10,
    dailyCapVisits: 1,
    estimatedWaxPerVisit: 350,
    dailyCapWax: 350,
    scheduleSummary: 'Every 2 hours at :50 (10 min)',
    tip: 'Burn the darkness on the turtle shell and gather underwater clams once per day.',
  ),
  dreamsSkater(
    id: 'dreams_skater',
    title: 'Dreams Skater',
    shortTitle: 'Skater',
    realm: SkyRealm.valleyOfTriumph,
    area: 'Village of Dreams',
    durationMinutes: 15,
    dailyCapVisits: 1,
    estimatedWaxPerVisit: 250,
    dailyCapWax: 250,
    scheduleSummary: 'Fri–Sun, every 2 hours at :00 (15 min)',
    tip: 'Follow the skating spirit on the Village ice rink for floating wax trails.',
  );

  const WaxEventType({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.realm,
    required this.area,
    required this.durationMinutes,
    required this.dailyCapVisits,
    required this.estimatedWaxPerVisit,
    required this.dailyCapWax,
    required this.scheduleSummary,
    required this.tip,
  });

  final String id;
  final String title;
  final String shortTitle;
  final SkyRealm realm;
  final String area;
  final int durationMinutes;
  final int dailyCapVisits;
  final int estimatedWaxPerVisit;
  final int dailyCapWax;
  final String scheduleSummary;
  final String tip;

  Duration get duration => Duration(minutes: durationMinutes);
}

/// A concrete scheduled occurrence of a [WaxEventType].
class WaxEventOccurrence {
  const WaxEventOccurrence({
    required this.type,
    required this.startUtc,
    required this.endUtc,
  });

  final WaxEventType type;
  final DateTime startUtc;
  final DateTime endUtc;

  bool isActiveAt(DateTime nowUtc) =>
      !nowUtc.isBefore(startUtc) && nowUtc.isBefore(endUtc);

  bool hasEndedAt(DateTime nowUtc) => !nowUtc.isBefore(endUtc);

  Duration timeUntilStart(DateTime nowUtc) {
    final diff = startUtc.difference(nowUtc);
    return diff.isNegative ? Duration.zero : diff;
  }

  Duration timeRemaining(DateTime nowUtc) {
    final diff = endUtc.difference(nowUtc);
    return diff.isNegative ? Duration.zero : diff;
  }
}
