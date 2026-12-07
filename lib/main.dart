import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:skylight/data/repositories/live_events_repository.dart';
import 'package:skylight/data/repositories/planner_repository.dart';
import 'package:skylight/data/repositories/reminder_repository.dart';
import 'package:skylight/data/services/notification_service.dart';
import 'package:skylight/data/services/storage_service.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:skylight/routing/app_router.dart';
import 'package:skylight/ui/core/theme/skylight_theme.dart';
import 'package:skylight/ui/features/calculator/view_models/calculator_view_model.dart';
import 'package:skylight/ui/features/planner/view_models/planner_view_model.dart';
import 'package:skylight/ui/features/today/view_models/sky_schedule_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SkyTime.ensureInitialized();
  runApp(const SkyLightApp());
}

/// Root widget for the SkyLight companion app.
class SkyLightApp extends StatefulWidget {
  const SkyLightApp({super.key, this.enableLiveTicker = true});

  final bool enableLiveTicker;

  @override
  State<SkyLightApp> createState() => _SkyLightAppState();
}

class _SkyLightAppState extends State<SkyLightApp> {
  late final SkyScheduleViewModel _scheduleViewModel;
  late final CalculatorViewModel _calculatorViewModel;
  late final PlannerViewModel _plannerViewModel;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final storage = StorageService();
    final notifications = NotificationService();

    _scheduleViewModel = SkyScheduleViewModel(
      reminderRepository: ReminderRepository(
        storageService: storage,
        notificationService: notifications,
      ),
      liveEventsRepository: LiveEventsRepository(storageService: storage),
      enableTicker: widget.enableLiveTicker,
    );
    _calculatorViewModel = CalculatorViewModel();
    _plannerViewModel = PlannerViewModel(
      repository: PlannerRepository(storageService: storage),
    );

    _router = createAppRouter(
      scheduleViewModel: _scheduleViewModel,
      calculatorViewModel: _calculatorViewModel,
      plannerViewModel: _plannerViewModel,
    );

    unawaited(_scheduleViewModel.load());
    unawaited(_plannerViewModel.load());
  }

  @override
  void dispose() {
    _router.dispose();
    _scheduleViewModel.dispose();
    _calculatorViewModel.dispose();
    _plannerViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _scheduleViewModel,
      builder: (context, _) {
        final useDark = _scheduleViewModel.settings.useDarkTheme;
        return MaterialApp.router(
          title: 'SkyLight',
          debugShowCheckedModeBanner: false,
          theme: SkyLightTheme.light(),
          darkTheme: SkyLightTheme.dark(),
          themeMode: useDark ? ThemeMode.dark : ThemeMode.light,
          routerConfig: _router,
        );
      },
    );
  }
}
