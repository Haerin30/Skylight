import 'package:flutter/material.dart';
import 'package:skylight/data/repositories/live_events_repository.dart';
import 'package:skylight/domain/models/wax_event.dart';
import 'package:skylight/domain/use_cases/notification_scheduler.dart';
import 'package:skylight/ui/core/widgets/sky_widgets.dart';
import 'package:skylight/ui/features/today/view_models/sky_schedule_view_model.dart';

/// Settings, Live Events Remote Sync & Notification preferences screen.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.viewModel});

  final SkyScheduleViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final s = viewModel.settings;
        final theme = Theme.of(context);
        final lastSynced = viewModel.lastSyncedUtc;
        final syncStatus = lastSynced == null
            ? 'Using bundled offline catalog'
            : 'Synced ${formatSkyDate(lastSynced, s)}, ${formatSkyClockTime(lastSynced, s, includeZoneSuffix: true)}';

        return Scaffold(
          appBar: AppBar(title: const Text('Settings & Reminders')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              const SectionHeader(title: 'Appearance & Clock'),
              const SizedBox(height: 8),
              SkyCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Starlight Dark Theme'),
                      subtitle: const Text(
                        'Twilight indigo & candle gold palette',
                      ),
                      value: s.useDarkTheme,
                      onChanged: (v) =>
                          viewModel.updateSettings(s.copyWith(useDarkTheme: v)),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Display Timezone'),
                      subtitle: Text(s.displayTimezone.displayName),
                      trailing: Chip(
                        label: Text(s.displayTimezone.shortLabel),
                        visualDensity: VisualDensity.compact,
                      ),
                      onTap: () => showTimezonePickerDialog(
                        context,
                        current: s.displayTimezone,
                        onSelected: (zone) => viewModel.updateSettings(
                          s.copyWith(displayTimezone: zone),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('24-Hour Clock'),
                      value: s.use24HourFormat,
                      onChanged: (v) => viewModel.updateSettings(
                        s.copyWith(use24HourFormat: v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SectionHeader(
                title: 'Live Events Remote Sync',
                trailing: Text(
                  viewModel.liveEventsSource.label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SkyCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      syncStatus,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      viewModel.manifestUrl,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (viewModel.lastSyncError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        viewModel.lastSyncError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () =>
                              _showManifestUrlDialog(context, viewModel),
                          icon: const Icon(Icons.link, size: 16),
                          label: const Text('Edit URL'),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.tonalIcon(
                          onPressed: viewModel.isSyncingLiveEvents
                              ? null
                              : () async {
                                  final ok = await viewModel.syncLiveEvents();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? 'Live Seasons, Days Of & TS presets updated!'
                                            : 'Could not sync: ${viewModel.lastSyncError ?? 'check connection'}',
                                      ),
                                    ),
                                  );
                                },
                          icon: viewModel.isSyncingLiveEvents
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.cloud_download_outlined,
                                  size: 18,
                                ),
                          label: const Text('Sync Now'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SectionHeader(
                title: 'Notification Rules',
                trailing: Text(
                  '${viewModel.queuedAlertsCount}/${NotificationScheduler.maxQueuedAlerts} queued',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SkyCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Rolling 36-hour alert queue stays safely under the iOS 64-notification cap.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.tonal(
                          onPressed: () async {
                            final granted = await viewModel
                                .requestPermissions();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  granted
                                      ? 'Notification permissions granted.'
                                      : 'Reminder queue updated (enable OS alerts on mobile device).',
                                ),
                              ),
                            );
                          },
                          child: const Text('Enable OS'),
                        ),
                      ],
                    ),
                    const Divider(height: 22),
                    Text(
                      'Alert Lead Time',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [0, 5, 10, 15].map((mins) {
                        return ChoiceChip(
                          label: Text(
                            mins == 0 ? 'At start' : '$mins min before',
                          ),
                          selected: s.leadMinutes == mins,
                          onSelected: (_) => viewModel.updateSettings(
                            s.copyWith(leadMinutes: mins),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SkyCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Mute After Daily Cap'),
                      subtitle: const Text(
                        'Stop alerting once marked done on Today checklist',
                      ),
                      value: s.muteAfterDailyCap,
                      onChanged: (v) => viewModel.updateSettings(
                        s.copyWith(muteAfterDailyCap: v),
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('Quiet Hours'),
                      subtitle: Text(
                        'Suppress alerts from ${s.quietStartHour.toString().padLeft(2, '0')}:00 '
                        'to ${s.quietEndHour.toString().padLeft(2, '0')}:00 ${s.displayTimezone.shortLabel}',
                      ),
                      value: s.quietHoursEnabled,
                      onChanged: (v) => viewModel.updateSettings(
                        s.copyWith(quietHoursEnabled: v),
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('Shard Eruption Alerts'),
                      value: s.shardRemindersEnabled,
                      onChanged: (v) => viewModel.updateSettings(
                        s.copyWith(shardRemindersEnabled: v),
                      ),
                    ),
                    if (s.shardRemindersEnabled) ...[
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('Red Shards Only'),
                        subtitle: const Text(
                          'Only alert for Ascended Candle (Red) shards',
                        ),
                        value: s.redShardsOnly,
                        onChanged: (v) => viewModel.updateSettings(
                          s.copyWith(redShardsOnly: v),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Wax Event Alerts'),
              const SizedBox(height: 8),
              SkyCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: WaxEventType.values.map((type) {
                    final enabled = s.enabledWaxEvents.contains(type);
                    return Column(
                      children: [
                        SwitchListTile(
                          title: Text(type.title),
                          subtitle: Text(type.scheduleSummary),
                          value: enabled,
                          onChanged: (_) => viewModel.toggleWaxReminder(type),
                        ),
                        if (type != WaxEventType.values.last)
                          const Divider(height: 1),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showManifestUrlDialog(
    BuildContext context,
    SkyScheduleViewModel vm,
  ) async {
    final ctrl = TextEditingController(text: vm.manifestUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remote Manifest URL'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'JSON URL',
            hintText: LiveEventsRepository.defaultManifestUrl,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              ctrl.text = LiveEventsRepository.defaultManifestUrl;
            },
            child: const Text('Reset Default'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              vm.updateManifestUrl(ctrl.text);
              Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
