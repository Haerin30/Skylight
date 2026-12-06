import 'package:flutter_test/flutter_test.dart';
import 'package:skylight/domain/use_cases/chevron_calculator.dart';

void main() {
  group('ChevronCalculator', () {
    const calc = ChevronCalculator();

    test('matches exact Sky Daily Light cumulative wax thresholds', () {
      expect(calc.waxRequiredForCandles(5), 470);
      expect(calc.waxRequiredForCandles(10), 1165);
      expect(calc.waxRequiredForCandles(15), 2055);
      expect(calc.waxRequiredForCandles(20), 4195);
    });

    test('tracks chevron tier drops at 5, 10, and 15 candles', () {
      expect(calc.statusFromWax(0).chevronsRemaining, 3);
      expect(calc.statusFromWax(469).chevronsRemaining, 3);
      expect(calc.statusFromWax(470).forgedCandles, 5);
      expect(calc.statusFromWax(470).chevronsRemaining, 2);
      expect(calc.statusFromWax(1165).forgedCandles, 10);
      expect(calc.statusFromWax(1165).chevronsRemaining, 1);
      expect(calc.statusFromWax(2055).forgedCandles, 15);
      expect(calc.statusFromWax(2055).chevronsRemaining, 0);
      expect(calc.statusFromWax(4195).forgedCandles, 20);
    });

    test('simulates wax runs and solves daily candle targets', () {
      final totalWax = calc.simulateTotalWax(
        startingCandles: 0,
        presetCounts: {'geyser': 2, 'grandma': 2, 'turtle': 1},
      );
      // 2*250 + 2*500 + 350 = 1850 wax
      expect(totalWax, 1850);

      final status = calc.statusFromWax(totalWax);
      expect(status.forgedCandles, 13);
      expect(status.chevronsRemaining, 1);

      final goal15 = calc.solveTarget(currentWax: totalWax, targetCandles: 15);
      expect(goal15.isAlreadyReached, isFalse);
      expect(goal15.additionalWaxNeeded, 2055 - 1850);
      expect(goal15.suggestions, isNotEmpty);
    });
  });
}
