import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skylight/domain/models/reminder_settings.dart';
import 'package:skylight/domain/models/sky_realm.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';

/// Formats a UTC timestamp in the user's selected display timezone (default: PHT).
String formatSkyClockTime(
  DateTime utcTime,
  ReminderSettings settings, {
  bool includeZoneSuffix = false,
}) {
  final displayTime = SkyTime.toDisplayTime(utcTime, settings.displayTimezone);
  final pattern = settings.use24HourFormat ? 'HH:mm' : 'h:mm a';
  final formatted = DateFormat(pattern).format(displayTime);
  if (!includeZoneSuffix) return formatted;
  return '$formatted ${settings.displayTimezone.shortLabel}';
}

/// Formats a UTC timestamp's date (`EEE, MMM d`) in the selected display timezone.
String formatSkyDate(DateTime utcTime, ReminderSettings settings) {
  final displayTime = SkyTime.toDisplayTime(utcTime, settings.displayTimezone);
  return DateFormat('EEE, MMM d').format(displayTime);
}

/// Opens a modal dialog to switch between Philippine Time (PHT), Device Local,
/// Sky Server Time (PT), and other regional timezones.
Future<void> showTimezonePickerDialog(
  BuildContext context, {
  required SkyDisplayTimezone current,
  required ValueChanged<SkyDisplayTimezone> onSelected,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Display Timezone'),
      children: SkyDisplayTimezone.values.map((zone) {
        final selected = zone == current;
        return SimpleDialogOption(
          onPressed: () {
            onSelected(zone);
            Navigator.of(ctx).pop();
          },
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: selected
                    ? Theme.of(ctx).colorScheme.primary
                    : Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  zone.displayName,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              Text(
                zone.shortLabel,
                style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                  color: Theme.of(ctx).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    ),
  );
}

/// Consistent bordered card wrapper used across all SkyLight screens.
class SkyCard extends StatelessWidget {
  const SkyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final outline = borderColor ?? theme.colorScheme.outlineVariant;
    final radius = BorderRadius.circular(18);

    return Material(
      color: gradient == null ? theme.colorScheme.surface : Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: outline),
      ),
      child: Ink(
        decoration: gradient != null
            ? BoxDecoration(gradient: gradient, borderRadius: radius)
            : null,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Compact section title with optional trailing widget.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

/// Small tinted badge showing a Sky realm.
class RealmBadge extends StatelessWidget {
  const RealmBadge({super.key, required this.realm});

  final SkyRealm realm;

  @override
  Widget build(BuildContext context) {
    final accent = Color(realm.accentHex);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        realm.shortName,
        style: TextStyle(
          color: accent,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Generic compact status pill (e.g. "LIVE", "RED SHARD", "ON TRACK").
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tabular countdown text so digits do not jitter every second.
class TabularCountdownText extends StatelessWidget {
  const TabularCountdownText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: (style ?? const TextStyle()).copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
