import 'package:skylight/domain/models/wax_event.dart';

/// Per-event reminder delivery mode.
enum WaxAlertMode {
  off(id: 'off', label: 'Off'),
  notification(id: 'notification', label: 'Notify'),
  alarm(id: 'alarm', label: 'Alarm');

  const WaxAlertMode({required this.id, required this.label});

  final String id;
  final String label;

  WaxAlertMode get nextCycle => switch (this) {
    WaxAlertMode.off => WaxAlertMode.notification,
    WaxAlertMode.notification => WaxAlertMode.alarm,
    WaxAlertMode.alarm => WaxAlertMode.off,
  };

  static WaxAlertMode fromId(String? id) {
    return WaxAlertMode.values.firstWhere(
      (m) => m.id == id,
      orElse: () => WaxAlertMode.off,
    );
  }
}

/// Selectable display timezones for all clocks, schedules, and quiet hours.
enum SkyDisplayTimezone {
  philippines(
    id: 'philippines',
    ianaId: 'Asia/Manila',
    shortLabel: 'PHT',
    displayName: 'Philippine Time (UTC+8)',
  ),
  deviceLocal(
    id: 'device_local',
    ianaId: null,
    shortLabel: 'Local',
    displayName: 'Device Local Time',
  ),
  skyPacific(
    id: 'sky_pacific',
    ianaId: 'America/Los_Angeles',
    shortLabel: 'PT',
    displayName: 'Sky Server Time (PT)',
  ),
  singapore(
    id: 'singapore',
    ianaId: 'Asia/Singapore',
    shortLabel: 'SGT',
    displayName: 'Singapore / Malaysia (UTC+8)',
  ),
  tokyo(
    id: 'tokyo',
    ianaId: 'Asia/Tokyo',
    shortLabel: 'JST',
    displayName: 'Japan / Korea (UTC+9)',
  ),
  utc(id: 'utc', ianaId: 'UTC', shortLabel: 'UTC', displayName: 'UTC (GMT+0)');

  const SkyDisplayTimezone({
    required this.id,
    required this.ianaId,
    required this.shortLabel,
    required this.displayName,
  });

  final String id;
  final String? ianaId;
  final String shortLabel;
  final String displayName;

  static SkyDisplayTimezone fromId(String? id) {
    return SkyDisplayTimezone.values.firstWhere(
      (z) => z.id == id,
      orElse: () => SkyDisplayTimezone.philippines,
    );
  }
}

/// User preferences for reminders, alarms, time display, and theme.
class ReminderSettings {
  const ReminderSettings({
    this.waxAlertModes = defaultAlertModes,
    this.leadMinutes = 5,
    this.quietHoursEnabled = true,
    this.quietStartHour = 23,
    this.quietEndHour = 7,
    this.muteAfterDailyCap = true,
    this.use24HourFormat = false,
    this.displayTimezone = SkyDisplayTimezone.philippines,
    this.useDarkTheme = true,
  });

  static const Map<WaxEventType, WaxAlertMode> defaultAlertModes = {
    WaxEventType.geyser: WaxAlertMode.notification,
    WaxEventType.grandma: WaxAlertMode.notification,
    WaxEventType.turtle: WaxAlertMode.notification,
    WaxEventType.dreamsSkater: WaxAlertMode.off,
  };

  final Map<WaxEventType, WaxAlertMode> waxAlertModes;
  final int leadMinutes;
  final bool quietHoursEnabled;
  final int quietStartHour;
  final int quietEndHour;
  final bool muteAfterDailyCap;
  final bool use24HourFormat;
  final SkyDisplayTimezone displayTimezone;
  final bool useDarkTheme;

  WaxAlertMode alertModeFor(WaxEventType type) =>
      waxAlertModes[type] ?? WaxAlertMode.off;

  Set<WaxEventType> get enabledWaxEvents => WaxEventType.values
      .where((t) => alertModeFor(t) != WaxAlertMode.off)
      .toSet();

  bool get hasAnyAlarmEnabled =>
      WaxEventType.values.any((t) => alertModeFor(t) == WaxAlertMode.alarm);

  ReminderSettings withAlertMode(WaxEventType type, WaxAlertMode mode) {
    return copyWith(waxAlertModes: {...waxAlertModes, type: mode});
  }

  bool isInQuietHours(DateTime displayTime) {
    if (!quietHoursEnabled) return false;
    final hour = displayTime.hour;
    if (quietStartHour == quietEndHour) return false;
    if (quietStartHour < quietEndHour) {
      return hour >= quietStartHour && hour < quietEndHour;
    }
    // Wraps midnight (e.g., 23 -> 7).
    return hour >= quietStartHour || hour < quietEndHour;
  }

  ReminderSettings copyWith({
    Map<WaxEventType, WaxAlertMode>? waxAlertModes,
    int? leadMinutes,
    bool? quietHoursEnabled,
    int? quietStartHour,
    int? quietEndHour,
    bool? muteAfterDailyCap,
    bool? use24HourFormat,
    SkyDisplayTimezone? displayTimezone,
    bool? useDarkTheme,
  }) {
    return ReminderSettings(
      waxAlertModes: waxAlertModes ?? this.waxAlertModes,
      leadMinutes: leadMinutes ?? this.leadMinutes,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietEndHour: quietEndHour ?? this.quietEndHour,
      muteAfterDailyCap: muteAfterDailyCap ?? this.muteAfterDailyCap,
      use24HourFormat: use24HourFormat ?? this.use24HourFormat,
      displayTimezone: displayTimezone ?? this.displayTimezone,
      useDarkTheme: useDarkTheme ?? this.useDarkTheme,
    );
  }

  Map<String, dynamic> toJson() => {
    'waxAlertModes': {
      for (final type in WaxEventType.values) type.id: alertModeFor(type).id,
    },
    'leadMinutes': leadMinutes,
    'quietHoursEnabled': quietHoursEnabled,
    'quietStartHour': quietStartHour,
    'quietEndHour': quietEndHour,
    'muteAfterDailyCap': muteAfterDailyCap,
    'use24HourFormat': use24HourFormat,
    'displayTimezone': displayTimezone.id,
    'useDarkTheme': useDarkTheme,
  };

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    final Map<WaxEventType, WaxAlertMode> parsedModes;
    final rawModes = json['waxAlertModes'];
    if (rawModes is Map<String, dynamic>) {
      parsedModes = {
        for (final type in WaxEventType.values)
          type: WaxAlertMode.fromId(rawModes[type.id] as String?),
      };
    } else {
      // Backward compatibility for earlier saved `enabledWaxEvents` lists.
      final rawIds =
          (json['enabledWaxEvents'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          {'geyser', 'grandma', 'turtle'};
      parsedModes = {
        for (final type in WaxEventType.values)
          type: rawIds.contains(type.id)
              ? WaxAlertMode.notification
              : WaxAlertMode.off,
      };
    }

    final tzId = json['displayTimezone'] as String?;
    final legacyShowPt = json['showPacificTime'] as bool? ?? false;
    final resolvedTz = tzId != null
        ? SkyDisplayTimezone.fromId(tzId)
        : (legacyShowPt
              ? SkyDisplayTimezone.skyPacific
              : SkyDisplayTimezone.philippines);

    return ReminderSettings(
      waxAlertModes: parsedModes,
      leadMinutes: (json['leadMinutes'] as num?)?.toInt() ?? 5,
      quietHoursEnabled: json['quietHoursEnabled'] as bool? ?? true,
      quietStartHour: (json['quietStartHour'] as num?)?.toInt() ?? 23,
      quietEndHour: (json['quietEndHour'] as num?)?.toInt() ?? 7,
      muteAfterDailyCap: json['muteAfterDailyCap'] as bool? ?? true,
      use24HourFormat: json['use24HourFormat'] as bool? ?? false,
      displayTimezone: resolvedTz,
      useDarkTheme: json['useDarkTheme'] as bool? ?? true,
    );
  }
}

/// Tracks daily wax caps and routine check-ins (resets every day at Sky daily reset).
class DailyChecklist {
  const DailyChecklist({
    required this.pacificDateKey,
    this.geyserVisits = 0,
    this.grandmaVisits = 0,
    this.turtleDone = false,
    this.skaterDone = false,
    this.shardDone = false,
    this.dailyQuestsDone = false,
  });

  final String pacificDateKey;
  final int geyserVisits;
  final int grandmaVisits;
  final bool turtleDone;
  final bool skaterDone;
  final bool shardDone;
  final bool dailyQuestsDone;

  bool isCappedFor(WaxEventType type) => switch (type) {
    WaxEventType.geyser => geyserVisits >= type.dailyCapVisits,
    WaxEventType.grandma => grandmaVisits >= type.dailyCapVisits,
    WaxEventType.turtle => turtleDone,
    WaxEventType.dreamsSkater => skaterDone,
  };

  DailyChecklist copyWith({
    String? pacificDateKey,
    int? geyserVisits,
    int? grandmaVisits,
    bool? turtleDone,
    bool? skaterDone,
    bool? shardDone,
    bool? dailyQuestsDone,
  }) {
    return DailyChecklist(
      pacificDateKey: pacificDateKey ?? this.pacificDateKey,
      geyserVisits: geyserVisits ?? this.geyserVisits,
      grandmaVisits: grandmaVisits ?? this.grandmaVisits,
      turtleDone: turtleDone ?? this.turtleDone,
      skaterDone: skaterDone ?? this.skaterDone,
      shardDone: shardDone ?? this.shardDone,
      dailyQuestsDone: dailyQuestsDone ?? this.dailyQuestsDone,
    );
  }

  Map<String, dynamic> toJson() => {
    'pacificDateKey': pacificDateKey,
    'geyserVisits': geyserVisits,
    'grandmaVisits': grandmaVisits,
    'turtleDone': turtleDone,
    'skaterDone': skaterDone,
    'shardDone': shardDone,
    'dailyQuestsDone': dailyQuestsDone,
  };

  factory DailyChecklist.fromJson(Map<String, dynamic> json) {
    return DailyChecklist(
      pacificDateKey: json['pacificDateKey'] as String? ?? '',
      geyserVisits: (json['geyserVisits'] as num?)?.toInt() ?? 0,
      grandmaVisits: (json['grandmaVisits'] as num?)?.toInt() ?? 0,
      turtleDone: json['turtleDone'] as bool? ?? false,
      skaterDone: json['skaterDone'] as bool? ?? false,
      shardDone: json['shardDone'] as bool? ?? false,
      dailyQuestsDone: json['dailyQuestsDone'] as bool? ?? false,
    );
  }
}
