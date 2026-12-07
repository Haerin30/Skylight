import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:skylight/data/repositories/reminder_repository.dart';
import 'package:skylight/domain/models/major_event.dart';
import 'package:skylight/domain/models/reminder_settings.dart';
import 'package:skylight/domain/models/shard_info.dart';
import 'package:skylight/domain/models/wax_event.dart';
import 'package:skylight/domain/use_cases/reset_countdown_engine.dart';
import 'package:skylight/domain/use_cases/shard_eruption_engine.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:skylight/domain/use_cases/wax_schedule_engine.dart';

/// Shared ViewModel driving live Sky timers, wax reminders, Shards, and Settings.
class SkyScheduleViewModel extends ChangeNotifier {
  SkyScheduleViewModel({
    required ReminderRepository reminderRepository,
    this._waxEngine = const WaxScheduleEngine(),
    this._shardEngine = const ShardEruptionEngine(),
    this._resetEngine = const ResetCountdownEngine(),
    DateTime Function()? clock,
    bool enableTicker = true,
  }) : _reminderRepo = reminderRepository,
       _clock = clock ?? (() => DateTime.now().toUtc()) {
    SkyTime.ensureInitialized();
    _nowUtc = _clock();
    _checklist = DailyChecklist(
      pacificDateKey: SkyTime.pacificDateKey(_nowUtc),
    );
    _recomputeSchedules();

    if (enableTicker) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    }
  }

  final ReminderRepository _reminderRepo;
  final WaxScheduleEngine _waxEngine;
  final ShardEruptionEngine _shardEngine;
  final ResetCountdownEngine _resetEngine;
  final DateTime Function() _clock;
  Timer? _ticker;

  late DateTime _nowUtc;
  ReminderSettings _settings = const ReminderSettings();
  late DailyChecklist _checklist;
  bool _isLoaded = false;
  int _queuedAlertsCount = 0;

  List<WaxEventOccurrence> _upcomingWax = const [];
  List<ShardDayInfo> _shardForecast = const [];
  List<MajorEventInfo> _majorEvents = const [];
  String _lastComputedDateKey = '';

  DateTime get nowUtc => _nowUtc;
  ReminderSettings get settings => _settings;
  DailyChecklist get checklist => _checklist;
  bool get isLoaded => _isLoaded;
  int get queuedAlertsCount => _queuedAlertsCount;

  List<WaxEventOccurrence> get upcomingWaxEvents => _upcomingWax;
  WaxEventOccurrence? get nextOrActiveWaxEvent =>
      _upcomingWax.isEmpty ? null : _upcomingWax.first;

  List<ShardDayInfo> get shardForecast => _shardForecast;
  ShardDayInfo get todayShard => _shardForecast.first;
  List<MajorEventInfo> get majorEvents => _majorEvents;

  Future<void> load() async {
    _nowUtc = _clock();
    _settings = await _reminderRepo.loadSettings();
    _checklist = await _reminderRepo.loadChecklist(_nowUtc);
    _recomputeSchedules();
    _isLoaded = true;
    notifyListeners();
    await _syncNotifications();
  }

  void _onTick() {
    _nowUtc = _clock();
    final currentKey = SkyTime.pacificDateKey(_nowUtc);

    // Refresh schedules whenever an event finishes or a new Pacific day begins.
    final needsRefresh =
        currentKey != _lastComputedDateKey ||
        (_upcomingWax.isNotEmpty && _upcomingWax.first.hasEndedAt(_nowUtc));

    if (currentKey != _checklist.pacificDateKey) {
      _checklist = DailyChecklist(pacificDateKey: currentKey);
      unawaited(_reminderRepo.saveChecklist(_checklist));
    }

    if (needsRefresh) {
      _recomputeSchedules();
      unawaited(_syncNotifications());
    }
    notifyListeners();
  }

  void _recomputeSchedules() {
    _lastComputedDateKey = SkyTime.pacificDateKey(_nowUtc);
    _upcomingWax = _waxEngine.upcomingEvents(
      _nowUtc,
      horizon: const Duration(hours: 24),
    );
    _shardForecast = _shardEngine.forecastDays(_nowUtc, days: 7);
    _majorEvents = _resetEngine.majorEventsAt(_nowUtc);
  }

  Future<void> updateSettings(ReminderSettings updated) async {
    _settings = updated;
    notifyListeners();
    await _reminderRepo.saveSettings(updated);
    await _syncNotifications();
  }

  Future<void> toggleWaxReminder(WaxEventType type) async {
    final next = Set<WaxEventType>.from(_settings.enabledWaxEvents);
    if (!next.remove(type)) {
      next.add(type);
    }
    await updateSettings(_settings.copyWith(enabledWaxEvents: next));
  }

  Future<void> cycleGeyserVisits() async {
    final nextVisits =
        (_checklist.geyserVisits + 1) %
        (WaxEventType.geyser.dailyCapVisits + 1);
    await _updateChecklist(_checklist.copyWith(geyserVisits: nextVisits));
  }

  Future<void> cycleGrandmaVisits() async {
    final nextVisits =
        (_checklist.grandmaVisits + 1) %
        (WaxEventType.grandma.dailyCapVisits + 1);
    await _updateChecklist(_checklist.copyWith(grandmaVisits: nextVisits));
  }

  Future<void> toggleTurtleDone() async {
    await _updateChecklist(
      _checklist.copyWith(turtleDone: !_checklist.turtleDone),
    );
  }

  Future<void> toggleSkaterDone() async {
    await _updateChecklist(
      _checklist.copyWith(skaterDone: !_checklist.skaterDone),
    );
  }

  Future<void> toggleShardDone() async {
    await _updateChecklist(
      _checklist.copyWith(shardDone: !_checklist.shardDone),
    );
  }

  Future<void> toggleDailyQuestsDone() async {
    await _updateChecklist(
      _checklist.copyWith(dailyQuestsDone: !_checklist.dailyQuestsDone),
    );
  }

  Future<bool> requestPermissions() async {
    final granted = await _reminderRepo.requestNotificationPermission();
    await _syncNotifications();
    return granted;
  }

  Future<void> _updateChecklist(DailyChecklist updated) async {
    _checklist = updated;
    notifyListeners();
    await _reminderRepo.saveChecklist(updated);
    await _syncNotifications();
  }

  Future<void> _syncNotifications() async {
    final queue = await _reminderRepo.syncNotifications(
      nowUtc: _nowUtc,
      settings: _settings,
      checklist: _checklist,
    );
    _queuedAlertsCount = queue.length;
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
