import 'package:crumb_trail/domain/step_timers.dart';
import 'package:flutter_test/flutter_test.dart';

Duration _first(String text) => findTimers(text).single.duration;

void main() {
  group('findTimers', () {
    test('minutes, hours and seconds', () {
      expect(_first('Bake for 25 minutes.'), const Duration(minutes: 25));
      expect(_first('Rest 1 hour'), const Duration(hours: 1));
      expect(_first('Prove 2 hrs'), const Duration(hours: 2));
      expect(_first('Whisk 30 seconds'), const Duration(seconds: 30));
      expect(_first('Simmer 10 mins'), const Duration(minutes: 10));
      expect(_first('Chill 45min'), const Duration(minutes: 45));
    });

    test('ranges use the low end and keep the written label', () {
      final t = findTimers('Bake 25–30 minutes until golden').single;
      expect(t.duration, const Duration(minutes: 25));
      expect(t.label, '25–30 minutes');
      expect(_first('cook 8 to 10 min'), const Duration(minutes: 8));
    });

    test('fractions, decimals and words', () {
      expect(_first('Roast 1½ hours'), const Duration(minutes: 90));
      expect(_first('Roast 1.5 hours'), const Duration(minutes: 90));
      expect(_first('Leave for an hour'), const Duration(hours: 1));
      expect(_first('Knead for five minutes'), const Duration(minutes: 5));
    });

    test('hours and minutes together', () {
      expect(_first('Bake 1 hour 15 minutes'), const Duration(minutes: 75));
      expect(_first('Bake 1h30m'), const Duration(minutes: 90));
    });

    test('several times in one step', () {
      final ts = findTimers('Fry 2 minutes, then bake 20 minutes.');
      expect(ts.map((t) => t.duration), [
        const Duration(minutes: 2),
        const Duration(minutes: 20),
      ]);
    });

    test(
      'the same time written twice is one timer, worded as first written',
      () {
        final t = findTimers(
          'Leave in the tin for at least 30 minutes, then lift out. ⏱ 30m',
        ).single;
        expect(t, const StepTimer(Duration(minutes: 30), '30 minutes'));
        expect(_first('Prove 1½ hours. ⏱ 1h 30m'), const Duration(minutes: 90));
      },
    );

    test('ignores things that are not times', () {
      expect(findTimers('Add 200 g sugar and 2 eggs'), isEmpty);
      expect(findTimers('Roll to 5 m long'), isEmpty);
      expect(findTimers('Use a 20 cm tin'), isEmpty);
      expect(findTimers('Mix well'), isEmpty);
    });
  });

  test('formatCountdown', () {
    expect(formatCountdown(const Duration(minutes: 4, seconds: 5)), '4:05');
    expect(formatCountdown(const Duration(hours: 1, minutes: 2)), '1:02:00');
    expect(formatCountdown(const Duration(seconds: -7)), '-0:07');
  });

  test('formatTimerLength', () {
    expect(formatTimerLength(const Duration(minutes: 90)), '1 h 30 min');
    expect(formatTimerLength(const Duration(minutes: 45)), '45 min');
    expect(formatTimerLength(const Duration(seconds: 30)), '30 s');
  });
}
