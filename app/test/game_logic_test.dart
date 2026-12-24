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

  group('fixed prefix & hints', () {
    test('first 3 letters are locked from the start', () {
      expect(kFixedPrefix, 3);
      expect(lockedCountFor(0), 3);
      expect(lockedCountFor(1), 4);
      expect(lockedCountFor(2), kWordLength);
      expect(lockedCountFor(3), kWordLength);
      expect(fixedPrefixOf('مدرسة', 3), 'مدر');
      expect(fixedPrefixOf('مدرسة', 4), 'مدرس');
    });

    test('composeGuess joins the fixed prefix with what the player typed', () {
      expect(composeGuess(answer: 'مدرسة', typed: 'سة', lockedCount: 3), 'مدرسه');
      expect(composeGuess(answer: 'مدرسة', typed: 'سه', lockedCount: 3), 'مدرسه');
      expect(composeGuess(answer: 'مدرسة', typed: 'ه', lockedCount: 4), 'مدرسه');
      // الزيادة بتتقص على قد الخانات الفاضية
      expect(composeGuess(answer: 'مدرسة', typed: 'سهم', lockedCount: 3), 'مدرسه');
    });

    test('evaluateGuess always marks locked letters correct and ignores them in counting', () {
      final allRight = evaluateGuess('مدرسة', 'مدرسه', lockedCount: 3);
      expect(allRight, everyElement(LetterStatus.correct));

      final wrongTail = evaluateGuess('مدرسة', 'مدرمم', lockedCount: 3);
      expect(wrongTail.sublist(0, 3), everyElement(LetterStatus.correct));
      expect(wrongTail[3], LetterStatus.absent);
      expect(wrongTail[4], LetterStatus.absent);

      // حرف مثبت مش بيتعد مرتين، فلو اتكتب تاني في خانة غلط يطلع رمادي
      final repeated = evaluateGuess('مدرسة', 'مدرسس', lockedCount: 4);
      expect(repeated.sublist(0, 4), everyElement(LetterStatus.correct));
      expect(repeated[4], LetterStatus.absent);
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
