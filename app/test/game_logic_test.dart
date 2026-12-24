import 'package:flutter_test/flutter_test.dart';
import 'package:wordgame/src/game_logic.dart';

void main() {
  group('normalizeArabic', () {
    test('unifies hamza forms and ta marbuta', () {
      expect(normalizeArabic('أحمد'), 'احمد');
      expect(normalizeArabic('إسلام'), 'اسلام');
      expect(normalizeArabic('مدرسة'), 'مدرسه');
      expect(normalizeArabic('مستشفى'), 'مستشفي');
    });
  });

  group('evaluateGuess', () {
    test('marks all correct for same normalized word', () {
      final result = evaluateGuess('مدرسة', 'مدرسه');
      expect(result, everyElement(LetterStatus.correct));
    });

    test('handles duplicate letters correctly', () {
      final result = evaluateGuess('مدرسة', 'ممممم');
      expect(result, [
        LetterStatus.correct,
        LetterStatus.absent,
        LetterStatus.absent,
        LetterStatus.absent,
        LetterStatus.absent,
      ]);
    });

    test('marks present letters in wrong position', () {
      final result = evaluateGuess('مدرسة', 'سردمة');
      expect(result, [
        LetterStatus.present,
        LetterStatus.present,
        LetterStatus.present,
        LetterStatus.present,
        LetterStatus.correct,
      ]);
    });
  });

  group('dates', () {
    test('date keys and puzzle numbers', () {
      expect(dateKey(DateTime(2026, 12, 24)), '2026-12-24');
      expect(previousDayKey('2026-01-01'), '2025-12-31');
      expect(puzzleNumberFor(DateTime(2026, 1, 1)), 1);
      expect(puzzleNumberFor(DateTime(2026, 1, 2)), 2);
    });
  });

  test('share text has emoji grid', () {
    final text = buildShareText(
      puzzleNumber: 10,
      guesses: ['مدرسه'],
      answer: 'مدرسة',
      won: true,
    );
    expect(text.contains('كلمة اليوم #10 1/6'), isTrue);
    expect(text.contains('🟩🟩🟩🟩🟩'), isTrue);
  });
}
