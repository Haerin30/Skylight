import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:skylight/domain/models/live_events_catalog.dart';
import 'package:skylight/domain/models/major_event.dart';
import 'package:skylight/domain/models/shard_info.dart';
import 'package:skylight/domain/models/wax_event.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:skylight/ui/core/theme/skylight_theme.dart';
import 'package:skylight/ui/core/widgets/sky_widgets.dart';
import 'package:skylight/ui/features/today/view_models/sky_schedule_view_model.dart';

/// Dashboard screen ("Today" tab): next wax event, today's shard, daily caps, resets.
class TodayView extends StatelessWidget {
  const TodayView({super.key, required this.viewModel});

  final SkyScheduleViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final now = viewModel.nowUtc;
        final settings = viewModel.settings;
        final nextWax = viewModel.nextOrActiveWaxEvent;
        final shard = viewModel.todayShard;
        final checklist = viewModel.checklist;
        final isDark = settings.useDarkTheme;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  color: Theme.of(context).colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Text('SkyLight'),
              ],
            ),
            actions: [
              IconButton(
                tooltip: isDark
                    ? 'Switch to Daylight'
                    : 'Switch to Starlight Dark',
                icon: Icon(
                  isDark ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
                ),
                onPressed: () => viewModel.updateSettings(
                  settings.copyWith(useDarkTheme: !isDark),
                ),
              ),
              IconButton(
                tooltip: 'Settings & Alerts',
                icon: const Icon(Icons.tune_rounded),
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              if (nextWax != null)
                _NextWaxHeroCard(
                  occurrence: nextWax,
                  nowUtc: now,
                  viewModel: viewModel,
                ),
              const SizedBox(height: 16),
              _TodayShardBanner(
                shard: shard,
                nowUtc: now,
                viewModel: viewModel,
              ),
              const SizedBox(height: 20),
              SectionHeader(
                title: 'Daily Wax & Routine',
                trailing: Text(
                  'Resets ${formatSkyClockTime(viewModel.majorEvents.first.targetUtc, settings, includeZoneSuffix: true)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SkyCard(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _RoutineChip(
                      label:
                          'Geyser ${checklist.geyserVisits}/${WaxEventType.geyser.dailyCapVisits}',
                      done: checklist.isCappedFor(WaxEventType.geyser),
                      icon: Icons.water_drop_outlined,
                      onTap: viewModel.cycleGeyserVisits,
                    ),
                    _RoutineChip(
                      label:
                          'Grandma ${checklist.grandmaVisits}/${WaxEventType.grandma.dailyCapVisits}',
                      done: checklist.isCappedFor(WaxEventType.grandma),
                      icon: Icons.local_dining_outlined,
                      onTap: viewModel.cycleGrandmaVisits,
                    ),
                    _RoutineChip(
                      label: 'Turtle',
                      done: checklist.turtleDone,
                      icon: Icons.wb_twilight_outlined,
                      onTap: viewModel.toggleTurtleDone,
                    ),
                    _RoutineChip(
                      label: 'Shard',
                      done: checklist.shardDone,
                      icon: Icons.diamond_outlined,
                      onTap: viewModel.toggleShardDone,
                    ),
                    _RoutineChip(
                      label: 'Daily Quests',
                      done: checklist.dailyQuestsDone,
                      icon: Icons.task_alt_outlined,
                      onTap: viewModel.toggleDailyQuestsDone,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (viewModel.activeSeason != null ||
                  viewModel.daysOfEvents.isNotEmpty) ...[
                _LiveSeasonSpotlightCard(
                  season: viewModel.activeSeason ?? viewModel.nextSeason,
                  nextDaysOf: viewModel.daysOfEvents.isEmpty
                      ? null
                      : viewModel.daysOfEvents.first,
                  nowUtc: now,
                ),
                const SizedBox(height: 20),
              ],
              SectionHeader(
                title: 'Major Resets & Spirits',
                trailing: TextButton(
                  onPressed: () => context.go('/events'),
                  child: const Text('All Events'),
                ),
              ),
              const SizedBox(height: 8),
              ...viewModel.majorEvents.map(
                (event) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _MajorResetTile(event: event, nowUtc: now),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NextWaxHeroCard extends StatelessWidget {
  const _NextWaxHeroCard({
    required this.occurrence,
    required this.nowUtc,
    required this.viewModel,
  });

  final WaxEventOccurrence occurrence;
  final DateTime nowUtc;
  final SkyScheduleViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isActive = occurrence.isActiveAt(nowUtc);
    final reminderOn = viewModel.settings.enabledWaxEvents.contains(
      occurrence.type,
    );
    final countdown = isActive
        ? occurrence.timeRemaining(nowUtc)
        : occurrence.timeUntilStart(nowUtc);

    return SkyCard(
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [const Color(0xFF1E2B52), const Color(0xFF131B34)]
            : [const Color(0xFFFFF7E6), const Color(0xFFF3EBDC)],
      ),
      borderColor: theme.colorScheme.primary.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(
                label: isActive ? 'ACTIVE NOW' : 'NEXT WAX EVENT',
                color: isActive
                    ? SkyColors.meadowGreen
                    : theme.colorScheme.primary,
                icon: isActive ? Icons.bolt : Icons.schedule,
              ),
              const SizedBox(width: 8),
              RealmBadge(realm: occurrence.type.realm),
              const Spacer(),
              IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                tooltip: reminderOn ? 'Mute reminder' : 'Enable reminder',
                onPressed: () => viewModel.toggleWaxReminder(occurrence.type),
                icon: Icon(
                  reminderOn
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_outlined,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            occurrence.type.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${occurrence.type.realm.name} • ${occurrence.type.area}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isActive ? 'Ends in' : 'Starts in',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TabularCountdownText(
                    SkyTime.formatCountdown(countdown),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Window (${viewModel.settings.displayTimezone.shortLabel})',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${formatSkyClockTime(occurrence.startUtc, viewModel.settings)} – '
                    '${formatSkyClockTime(occurrence.endUtc, viewModel.settings)}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayShardBanner extends StatelessWidget {
  const _TodayShardBanner({
    required this.shard,
    required this.nowUtc,
    required this.viewModel,
  });

  final ShardDayInfo shard;
  final DateTime nowUtc;
  final SkyScheduleViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRed = shard.color == ShardColor.red;
    final accent = !shard.hasShard
        ? theme.colorScheme.onSurfaceVariant
        : (isRed ? SkyColors.shardRed : SkyColors.shardBlack);

    final activeWindow = shard.activeWindowAt(nowUtc);
    final nextWindow = shard.nextWindowAt(nowUtc);

    String timingLine;
    if (!shard.hasShard) {
      timingLine = 'Peaceful skies across all realms today.';
    } else if (activeWindow != null) {
      timingLine =
          'Active now — ends in ${SkyTime.formatCountdown(activeWindow.endUtc.difference(nowUtc))}';
    } else if (nextWindow != null) {
      timingLine =
          'Next landing at ${formatSkyClockTime(nextWindow.landUtc, viewModel.settings)} '
          '(${SkyTime.formatCountdown(nextWindow.landUtc.difference(nowUtc))})';
    } else {
      timingLine = 'All shard windows for today have finished.';
    }

    return SkyCard(
      borderColor: shard.hasShard ? accent.withValues(alpha: 0.45) : null,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              shard.hasShard
                  ? Icons.auto_awesome_mosaic_rounded
                  : Icons.cloud_done_outlined,
              color: accent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      shard.hasShard ? shard.color!.label : 'No Shard Today',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (shard.realm != null) ...[
                      const SizedBox(width: 8),
                      RealmBadge(realm: shard.realm!),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                if (shard.hasShard)
                  Text(
                    '${shard.area} • ${shard.rewardLabel}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  timingLine,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: activeWindow != null
                        ? accent
                        : theme.colorScheme.onSurface,
                    fontWeight: activeWindow != null
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineChip extends StatelessWidget {
  const _RoutineChip({
    required this.label,
    required this.done,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final bool done;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = SkyColors.meadowGreen;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: done
              ? activeColor.withValues(alpha: 0.18)
              : theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.35,
                ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: done ? activeColor : theme.colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              done ? Icons.check_circle_rounded : icon,
              size: 16,
              color: done ? activeColor : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: done ? activeColor : theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MajorResetTile extends StatelessWidget {
  const _MajorResetTile({required this.event, required this.nowUtc});

  final MajorEventInfo event;
  final DateTime nowUtc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (event.type) {
      MajorEventType.dailyReset => Icons.wb_sunny_outlined,
      MajorEventType.edenReset => Icons.volcano_outlined,
      MajorEventType.travelingSpirit => Icons.hiking_rounded,
      _ => Icons.celebration_outlined,
    };
    final accent = switch (event.type) {
      MajorEventType.dailyReset => theme.colorScheme.primary,
      MajorEventType.edenReset => SkyColors.shardRed,
      MajorEventType.travelingSpirit => SkyColors.skyCyan,
      _ => SkyColors.meadowGreen,
    };

    return SkyCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      event.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (event.isActive) ...[
                      const SizedBox(width: 8),
                      StatusPill(label: 'HERE', color: SkyColors.meadowGreen),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  event.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                event.statusLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              TabularCountdownText(
                SkyTime.formatCountdown(event.timeRemaining(nowUtc)),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LiveSeasonSpotlightCard extends StatelessWidget {
  const _LiveSeasonSpotlightCard({
    required this.season,
    required this.nextDaysOf,
    required this.nowUtc,
  });

  final SkySeasonInfo? season;
  final DaysOfEventInfo? nextDaysOf;
  final DateTime nowUtc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SkyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (season != null) ...[
            Row(
              children: [
                StatusPill(
                  label: season!.isActiveAt(nowUtc)
                      ? 'ACTIVE SEASON'
                      : 'NEXT SEASON',
                  color: SkyColors.skyCyan,
                  icon: Icons.auto_stories_outlined,
                ),
                const Spacer(),
                TabularCountdownText(
                  season!.isActiveAt(nowUtc)
                      ? '${SkyTime.formatCountdown(season!.timeRemainingAt(nowUtc))} left'
                      : 'in ${SkyTime.formatCountdown(season!.timeRemainingAt(nowUtc))}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: SkyColors.skyCyan,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              season!.name,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (season!.isActiveAt(nowUtc)) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: season!.progressAt(nowUtc),
                  minHeight: 6,
                ),
              ),
            ],
          ],
          if (season != null && nextDaysOf != null) const Divider(height: 20),
          if (nextDaysOf != null)
            Row(
              children: [
                Icon(
                  Icons.celebration_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${nextDaysOf!.name} • ${nextDaysOf!.eventCurrency}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TabularCountdownText(
                  nextDaysOf!.isActiveAt(nowUtc)
                      ? 'LIVE'
                      : 'in ${SkyTime.formatCountdown(nextDaysOf!.timeUntilMilestone(nowUtc))}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: nextDaysOf!.isActiveAt(nowUtc)
                        ? SkyColors.meadowGreen
                        : theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
