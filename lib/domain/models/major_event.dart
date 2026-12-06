/// Major Sky: COTL reset or live event categories.
enum MajorEventType {
  dailyReset,
  edenReset,
  travelingSpirit,
  season,
  specialEvent,
}

/// Represents a major recurring reset or scheduled live event.
class MajorEventInfo {
  const MajorEventInfo({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.targetUtc,
    required this.isActive,
    required this.statusLabel,
  });

  final String id;
  final MajorEventType type;
  final String title;
  final String subtitle;

  /// Next key milestone timestamp (either start time if upcoming, or end time if active).
  final DateTime targetUtc;
  final bool isActive;
  final String statusLabel;

  Duration timeRemaining(DateTime nowUtc) {
    final diff = targetUtc.difference(nowUtc);
    return diff.isNegative ? Duration.zero : diff;
  }
}
