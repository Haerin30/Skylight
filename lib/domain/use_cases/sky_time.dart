import 'package:skylight/domain/models/reminder_settings.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Centralized timezone utilities for Sky: COTL.
///
/// Sky's game servers anchor events to `America/Los_Angeles` (PST/PDT), and
/// SkyLight converts every displayed timestamp into the user's chosen timezone
/// (defaulting to Philippine Time `Asia/Manila`, UTC+8).
class SkyTime {
  SkyTime._();

  static bool _initialized = false;
  static tz.Location? _pacific;

  /// Safe to call multiple times (e.g. in `main()` and in unit tests).
  static void ensureInitialized() {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    _pacific = tz.getLocation('America/Los_Angeles');
    _initialized = true;
  }

  static tz.Location get pacificLocation {
    ensureInitialized();
    return _pacific!;
  }

  /// Unwraps any [DateTime] (including [tz.TZDateTime]) into a pure Dart UTC
  /// [DateTime] so `.toLocal()` always uses the OS timezone rather than `tz.local`.
  static DateTime toNativeUtc(DateTime moment) {
    return DateTime.fromMicrosecondsSinceEpoch(
      moment.microsecondsSinceEpoch,
      isUtc: true,
    );
  }

  /// Converts any [DateTime] to Sky server Pacific Time (`America/Los_Angeles`).
  static tz.TZDateTime toPacific(DateTime moment) {
    ensureInitialized();
    return tz.TZDateTime.from(toNativeUtc(moment), pacificLocation);
  }

  /// Converts any [DateTime] into wall-clock components in the user's selected
  /// [SkyDisplayTimezone] (pure Dart [DateTime] for safe `DateFormat` display).
  static DateTime toDisplayTime(DateTime moment, SkyDisplayTimezone timezone) {
    ensureInitialized();
    final nativeUtc = toNativeUtc(moment);
    final iana = timezone.ianaId;
    if (iana == null) {
      return nativeUtc.toLocal();
    }
    final zoned = tz.TZDateTime.from(nativeUtc, tz.getLocation(iana));
    return DateTime(
      zoned.year,
      zoned.month,
      zoned.day,
      zoned.hour,
      zoned.minute,
      zoned.second,
      zoned.millisecond,
      zoned.microsecond,
    );
  }

  /// Builds a pure Dart UTC [DateTime] from Sky server Pacific calendar components.
  static DateTime pacificToUtc(
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
    int second = 0,
  ]) {
    ensureInitialized();
    final zoned = tz.TZDateTime(
      pacificLocation,
      year,
      month,
      day,
      hour,
      minute,
      second,
    );
    return toNativeUtc(zoned);
  }

  /// Stable `YYYY-MM-DD` key for the Sky server day containing [moment].
  static String pacificDateKey(DateTime moment) {
    final pt = toPacific(moment);
    final m = pt.month.toString().padLeft(2, '0');
    final d = pt.day.toString().padLeft(2, '0');
    return '${pt.year}-$m-$d';
  }

  /// Human-friendly countdown string (e.g. `2d 4h`, `1h 18m`, `08m 42s`).
  static String formatCountdown(Duration duration) {
    if (duration <= Duration.zero) return 'Now';
    final days = duration.inDays;
    final hours = duration.inHours.remainder(24);
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (days > 0) {
      return '${days}d ${hours}h ${minutes}m';
    }
    if (hours > 0) {
      return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
    }
    return '${minutes.toString().padLeft(2, '0')}m ${seconds.toString().padLeft(2, '0')}s';
  }
}
