import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:skylight/domain/models/live_events_catalog.dart';
import 'package:skylight/domain/models/shard_info.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:skylight/ui/core/theme/skylight_theme.dart';
import 'package:skylight/ui/core/widgets/sky_widgets.dart';
import 'package:skylight/ui/features/today/view_models/sky_schedule_view_model.dart';

enum _EventsSection { wax, shards, major }

/// Full Events & Shards tab: 24h wax timeline, 7-day Shard calendar, and Seasons/Days Of/Resets.
class EventsView extends StatefulWidget {
  const EventsView({super.key, required this.viewModel});

  final SkyScheduleViewModel viewModel;

  @override
  State<EventsView> createState() => _EventsViewState();
}

class _EventsViewState extends State<EventsView> {
  _EventsSection _section = _EventsSection.wax;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Events & Shards'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ActionChip(
                  avatar: const Icon(Icons.public, size: 16),
                  label: Text(vm.settings.displayTimezone.shortLabel),
                  onPressed: () => showTimezonePickerDialog(
                    context,
                    current: vm.settings.displayTimezone,
                    onSelected: (zone) => vm.updateSettings(
                      vm.settings.copyWith(displayTimezone: zone),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_EventsSection>(
                    segments: const [
                      ButtonSegment(
                        value: _EventsSection.wax,
                        label: Text('Wax (24h)'),
                        icon: Icon(
                          Icons.local_fire_department_outlined,
                          size: 18,
                        ),
                      ),
                      ButtonSegment(
                        value: _EventsSection.shards,
                        label: Text('Shards'),
                        icon: Icon(Icons.diamond_outlined, size: 18),
                      ),
                      ButtonSegment(
                        value: _EventsSection.major,
                        label: Text('Seasons'),
                        icon: Icon(Icons.celebration_outlined, size: 18),
                      ),
                    ],
                    selected: {_section},
                    onSelectionChanged: (selection) {
                      setState(() => _section = selection.first);
                    },
                  ),
                ),
              ),
              Expanded(
                child: switch (_section) {
                  _EventsSection.wax => _WaxTimelineList(viewModel: vm),
                  _EventsSection.shards => _ShardForecastList(viewModel: vm),
                  _EventsSection.major => _MajorEventsAndSeasonsList(
                    viewModel: vm,
                  ),
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WaxTimelineList extends StatelessWidget {
  const _WaxTimelineList({required this.viewModel});

  final SkyScheduleViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final now = viewModel.nowUtc;
    final events = viewModel.upcomingWaxEvents;
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: events.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final occ = events[index];
        final active = occ.isActiveAt(now);
        final bellEnabled = viewModel.settings.enabledWaxEvents.contains(
          occ.type,
        );
        final capped = viewModel.checklist.isCappedFor(occ.type);

        return SkyCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          borderColor: active ? SkyColors.meadowGreen : null,
          child: Row(
            children: [
              SizedBox(
                width: 74,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatSkyClockTime(occ.startUtc, viewModel.settings),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    TabularCountdownText(
                      active
                          ? 'LIVE'
                          : 'in ${SkyTime.formatCountdown(occ.timeUntilStart(now))}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: active
                            ? SkyColors.meadowGreen
                            : theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            occ.type.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        RealmBadge(realm: occ.type.realm),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${occ.type.area} • ~${occ.type.estimatedWaxPerVisit} wax'
                      '${capped ? ' • Capped today' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: bellEnabled
                    ? 'Mute ${occ.type.shortTitle}'
                    : 'Notify ${occ.type.shortTitle}',
                icon: Icon(
                  bellEnabled
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: bellEnabled
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                onPressed: () => viewModel.toggleWaxReminder(occ.type),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShardForecastList extends StatelessWidget {
  const _ShardForecastList({required this.viewModel});

  final SkyScheduleViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final days = viewModel.shardForecast;
    final theme = Theme.of(context);
    final now = viewModel.nowUtc;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: days.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final day = days[index];
        final isToday = index == 0;
        final isRed = day.color == ShardColor.red;
        final accent = !day.hasShard
            ? theme.colorScheme.onSurfaceVariant
            : (isRed ? SkyColors.shardRed : SkyColors.shardBlack);
        final dateLabel = day.windows.isNotEmpty
            ? formatSkyDate(day.windows.first.landUtc, viewModel.settings)
            : DateFormat('EEE, MMM d').format(day.pacificDate);
        final tzLabel = viewModel.settings.displayTimezone.shortLabel;

        return SkyCard(
          borderColor: isToday && day.hasShard
              ? accent.withValues(alpha: 0.6)
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    isToday
                        ? 'Today ($dateLabel • $tzLabel)'
                        : '$dateLabel • $tzLabel',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  StatusPill(
                    label: day.hasShard
                        ? day.color!.shortLabel.toUpperCase()
                        : 'NO SHARD',
                    color: accent,
                  ),
                ],
              ),
              if (day.hasShard) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (day.realm != null) RealmBadge(realm: day.realm!),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${day.area} • ${day.rewardLabel}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  day.color!.difficultyNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: day.windows.map((window) {
                    final active = window.isActiveAt(now);
                    final ended = window.hasEndedAt(now);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? accent.withValues(alpha: 0.2)
                            : theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active
                              ? accent
                              : theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Text(
                        '${formatSkyClockTime(window.landUtc, viewModel.settings)} – '
                        '${formatSkyClockTime(window.endUtc, viewModel.settings)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          decoration: ended ? TextDecoration.lineThrough : null,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: active
                              ? accent
                              : (ended
                                    ? theme.colorScheme.onSurfaceVariant
                                    : theme.colorScheme.onSurface),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ] else ...[
                const SizedBox(height: 6),
                Text(
                  'Rest day — no shard eruptions scheduled.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _MajorEventsAndSeasonsList extends StatelessWidget {
  const _MajorEventsAndSeasonsList({required this.viewModel});

  final SkyScheduleViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final now = viewModel.nowUtc;
    final theme = Theme.of(context);
    final activeSeason = viewModel.activeSeason ?? viewModel.nextSeason;
    final daysOf = viewModel.daysOfEvents;
    final featuredTs = viewModel.featuredSpirit;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        SectionHeader(
          title: 'Live Season & Catalog',
          trailing: TextButton.icon(
            onPressed: viewModel.isSyncingLiveEvents
                ? null
                : () async {
                    final ok = await viewModel.syncLiveEvents();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Live events synced from remote JSON!'
                              : 'Sync failed: ${viewModel.lastSyncError ?? 'offline'}',
                        ),
                      ),
                    );
                  },
            icon: viewModel.isSyncingLiveEvents
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync, size: 16),
            label: Text(viewModel.liveEventsSource.label),
          ),
        ),
        const SizedBox(height: 8),
        if (activeSeason != null) ...[
          _SeasonDetailCard(season: activeSeason, nowUtc: now),
          const SizedBox(height: 14),
        ],
        if (featuredTs != null) ...[
          _FeaturedSpiritCard(spirit: featuredTs, nowUtc: now),
          const SizedBox(height: 18),
        ],
        if (daysOf.isNotEmpty) ...[
          const SectionHeader(title: '"Days of..." Celebrations'),
          const SizedBox(height: 8),
          ...daysOf.map(
            (event) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _DaysOfCard(event: event, nowUtc: now),
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SectionHeader(title: 'Recurring Resets'),
        const SizedBox(height: 8),
        ...viewModel.majorEvents.map((event) {
          final targetFormatted = formatSkyClockTime(
            event.targetUtc,
            viewModel.settings,
            includeZoneSuffix: true,
          );
          final targetDate = formatSkyDate(event.targetUtc, viewModel.settings);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SkyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        event.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      StatusPill(
                        label: event.isActive
                            ? 'ACTIVE'
                            : event.statusLabel.toUpperCase(),
                        color: event.isActive
                            ? SkyColors.meadowGreen
                            : theme.colorScheme.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    event.subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      TabularCountdownText(
                        SkyTime.formatCountdown(event.timeRemaining(now)),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$targetDate • $targetFormatted',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _SeasonDetailCard extends StatelessWidget {
  const _SeasonDetailCard({required this.season, required this.nowUtc});

  final SkySeasonInfo season;
  final DateTime nowUtc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = season.isActiveAt(nowUtc);
    final pct = (season.progressAt(nowUtc) * 100).round();

    return SkyCard(
      borderColor: SkyColors.skyCyan.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(
                label: active ? 'CURRENT SEASON' : 'UPCOMING SEASON',
                color: SkyColors.skyCyan,
                icon: Icons.auto_stories_outlined,
              ),
              const Spacer(),
              Text(
                '~${season.estimatedTotalSeasonalCandles} Seasonal',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            season.name,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          if (season.tagline.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              season.tagline,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (active) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: season.progressAt(nowUtc),
                minHeight: 7,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              TabularCountdownText(
                active
                    ? '${SkyTime.formatCountdown(season.timeRemainingAt(nowUtc))} remaining'
                    : 'Starts in ${SkyTime.formatCountdown(season.timeRemainingAt(nowUtc))}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: SkyColors.skyCyan,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (active)
                Text(
                  '$pct% complete',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeaturedSpiritCard extends StatelessWidget {
  const _FeaturedSpiritCard({required this.spirit, required this.nowUtc});

  final TravelingSpiritPreset spirit;
  final DateTime nowUtc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = spirit.isActiveAt(nowUtc);

    return SkyCard(
      borderColor: theme.colorScheme.primary.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(
                label: active ? 'FEATURED TS (LIVE)' : 'FEATURED TS TREE',
                color: active
                    ? SkyColors.meadowGreen
                    : theme.colorScheme.primary,
                icon: Icons.hiking_rounded,
              ),
              const SizedBox(width: 8),
              RealmBadge(realm: spirit.realm),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            spirit.spiritName,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${spirit.seasonOrigin} • Full tree: '
            '${spirit.totalCandles} Candles, ${spirit.totalHearts} Hearts, ${spirit.totalAscended} AC',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: () => context.go('/planner'),
              icon: const Icon(Icons.playlist_add, size: 18),
              label: const Text('Import Tree in Planner'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DaysOfCard extends StatelessWidget {
  const _DaysOfCard({required this.event, required this.nowUtc});

  final DaysOfEventInfo event;
  final DateTime nowUtc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = event.isActiveAt(nowUtc);
    final rangeLabel =
        '${DateFormat('MMM d').format(event.startUtc.toLocal())} – '
        '${DateFormat('MMM d').format(event.endUtc.toLocal())}';

    return SkyCard(
      borderColor: active ? SkyColors.meadowGreen.withValues(alpha: 0.5) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StatusPill(
                label: active
                    ? 'LIVE • ${SkyTime.formatCountdown(event.timeUntilMilestone(nowUtc))}'
                    : 'IN ${SkyTime.formatCountdown(event.timeUntilMilestone(nowUtc))}',
                color: active
                    ? SkyColors.meadowGreen
                    : theme.colorScheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            event.description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.confirmation_number_outlined,
                size: 14,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${event.eventCurrency}: ${event.dailyTicketNote}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                rangeLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
