import 'package:flutter/material.dart';
import 'package:skylight/data/repositories/live_events_repository.dart';
import 'package:skylight/domain/models/reminder_settings.dart';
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
                title: 'Notification & Alarm Rules',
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
                    Text(
                      'Alarms play on your phone’s Alarm volume stream and loop until dismissed. '
                      'Rolling 36h queue stays safely under the iOS 64-alert limit.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            final granted = await viewModel
                                .requestPermissions();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  granted
                                      ? 'Alert & exact-alarm permissions granted.'
                                      : 'Reminder queue updated (enable OS alerts on mobile device).',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.notifications_active_outlined,
                            size: 18,
                          ),
                          label: const Text('Enable Alerts'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final scheduled = await viewModel
                                .scheduleTestAlarm();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  scheduled
                                      ? 'Test alarm set! Lock your screen — it will ring in 10 seconds.'
                                      : 'Test alarm is available on Android / iOS devices.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.alarm_add_rounded, size: 18),
                          label: const Text('Test Alarm (10s)'),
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
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Per-Event Alert Mode'),
              const SizedBox(height: 8),
              SkyCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: WaxEventType.values.map((type) {
                    final mode = s.alertModeFor(type);
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                type.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                type.scheduleSummary,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: SegmentedButton<WaxAlertMode>(
                                  showSelectedIcon: false,
                                  segments: const [
                                    ButtonSegment(
                                      value: WaxAlertMode.off,
                                      label: Text('Off'),
                                      icon: Icon(
                                        Icons.notifications_off_outlined,
                                        size: 16,
                                      ),
                                    ),
                                    ButtonSegment(
                                      value: WaxAlertMode.notification,
                                      label: Text('Notify'),
                                      icon: Icon(
                                        Icons.notifications_active_outlined,
                                        size: 16,
                                      ),
                                    ),
                                    ButtonSegment(
                                      value: WaxAlertMode.alarm,
                                      label: Text('Alarm'),
                                      icon: Icon(
                                        Icons.alarm_on_rounded,
                                        size: 16,
                                      ),
                                    ),
                                  ],
                                  selected: {mode},
                                  onSelectionChanged: (sel) => viewModel
                                      .setWaxAlertMode(type, sel.first),
                                ),
                              ),
                            ],
                          ),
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
