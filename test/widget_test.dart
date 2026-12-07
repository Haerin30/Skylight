import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skylight/domain/use_cases/sky_time.dart';
import 'package:skylight/main.dart';

void main() {
  setUpAll(SkyTime.ensureInitialized);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SkyLight renders all 4 tabs and Settings cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(const SkyLightApp(enableLiveTicker: false));
    await tester.pumpAndSettle();

    // Today tab
    expect(find.text('SkyLight'), findsOneWidget);
    expect(find.text('Daily Wax & Routine'), findsOneWidget);

    // Events tab
    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    expect(find.text('Events & Shards'), findsOneWidget);

    // Candles tab
    await tester.tap(find.text('Candles'));
    await tester.pumpAndSettle();
    expect(find.text('Candle Calculator'), findsOneWidget);

    // Planner tab
    await tester.tap(find.text('Planner'));
    await tester.pumpAndSettle();
    expect(find.text('Savings Planner'), findsOneWidget);

    // Back to Today -> open Settings
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Settings & Reminders'), findsOneWidget);
  });
}
