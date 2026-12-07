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

  testWidgets(
    'SkyLight renders all 4 tabs, Seasons, TS Presets, and Settings',
    (tester) async {
      await tester.pumpWidget(const SkyLightApp(enableLiveTicker: false));
      await tester.pumpAndSettle();

      // Today tab
      expect(find.text('SkyLight'), findsOneWidget);
      expect(find.text('Live Shard Calendar'), findsOneWidget);
      expect(find.text('Daily Wax & Routine'), findsOneWidget);

      // Events tab + Shards (sky-shards.com integration) + Seasons segment
      await tester.tap(find.text('Events'));
      await tester.pumpAndSettle();
      expect(find.text('Events & Shards'), findsOneWidget);
      await tester.tap(find.text('Shards'));
      await tester.pumpAndSettle();
      expect(find.text('Open sky-shards.com'), findsOneWidget);
      await tester.tap(find.text('Seasons'));
      await tester.pumpAndSettle();
      expect(find.text('Live Season & Catalog'), findsOneWidget);

      // Candles tab
      await tester.tap(find.text('Candles'));
      await tester.pumpAndSettle();
      expect(find.text('Candle Calculator'), findsOneWidget);

      // Planner tab + TS Trees preset sheet
      await tester.tap(find.text('Planner'));
      await tester.pumpAndSettle();
      expect(find.text('Savings Planner'), findsOneWidget);
      await tester.tap(find.text('TS Trees'));
      await tester.pumpAndSettle();
      expect(find.text('Traveling Spirit Tree Presets'), findsOneWidget);

      // Dismiss sheet -> Back to Today -> open Settings
      Navigator.of(tester.element(find.text('Traveling Spirit Tree Presets')))
          .pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Settings & Reminders'), findsOneWidget);
      expect(find.text('Live Events Remote Sync'), findsOneWidget);
      expect(find.text('Test Alarm (10s)'), findsOneWidget);
    },
  );
}
