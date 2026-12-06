import 'package:flutter/foundation.dart';
import 'package:skylight/domain/models/candle_chevron.dart';
import 'package:skylight/domain/use_cases/chevron_calculator.dart';

/// ViewModel for the Sky: COTL Candle & Chevron calculator tab.
class CalculatorViewModel extends ChangeNotifier {
  CalculatorViewModel({
    this._calculator = const ChevronCalculator(),
  });

  final ChevronCalculator _calculator;

  int _startingCandles = 0;
  int _targetCandles = 15;
  final Map<String, int> _presetCounts = {
    'geyser': 1,
    'grandma': 1,
    'turtle': 1,
  };

  int get startingCandles => _startingCandles;
  int get targetCandles => _targetCandles;
  List<WaxActivityPreset> get presets => ChevronCalculator.presets;

  int countForPreset(String id) => _presetCounts[id] ?? 0;

  int get plannedWax => _calculator.simulateTotalWax(
        startingCandles: _startingCandles,
        presetCounts: _presetCounts,
      );

  int get startingWax => _calculator.waxRequiredForCandles(_startingCandles);

  int get addedWax => (plannedWax - startingWax).clamp(0, plannedWax);

  ChevronStatus get projectedStatus => _calculator.statusFromWax(plannedWax);

  CandleTargetResult get targetResult => _calculator.solveTarget(
        currentWax: plannedWax,
        targetCandles: _targetCandles,
      );

  void setStartingCandles(int value) {
    final clamped = value.clamp(0, 20);
    if (_startingCandles == clamped) return;
    _startingCandles = clamped;
    notifyListeners();
  }

  void setTargetCandles(int value) {
    final clamped = value.clamp(1, 22);
    if (_targetCandles == clamped) return;
    _targetCandles = clamped;
    notifyListeners();
  }

  void updatePresetCount(String presetId, int delta) {
    final preset = ChevronCalculator.presets.firstWhere((p) => p.id == presetId);
    final current = _presetCounts[presetId] ?? 0;
    final next = (current + delta).clamp(0, preset.maxDailyCount);
    if (next == current) return;
    _presetCounts[presetId] = next;
    notifyListeners();
  }

  void resetAll() {
    _startingCandles = 0;
    _presetCounts.clear();
    notifyListeners();
  }
}
