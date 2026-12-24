import 'package:flutter_test/flutter_test.dart';
import 'package:wordgame/src/game_logic.dart';
import 'package:wordgame/src/l10n.dart';

void main() {
  group('normalizeArabic', () {
    test('unifies hamza forms and ta marbuta', () {
      expect(normalizeArabic('أحمد'), 'احمد');
      expect(normalizeArabic('إسلام'), 'اسلام');
      expect(normalizeArabic('مدرسة'), 'مدرسه');
      expect(normalizeArabic('مستشفى'), 'مستشفي');
    });

    test('strips tashkeel and tatweel and keeps distinct letters apart', () {
      expect(normalizeArabic('مَدْرَسَةٌ'), 'مدرسه');
      expect(normalizeArabic('مـــدرسة'), 'مدرسه');
      expect(normalizeArabic('ح'), 'ح');
      expect(normalizeArabic('ج'), 'ج');
      expect(normalizeArabic('خ'), 'خ');
    });
  });

  group('normalizeWord', () {
    test('english is upper-cased and trimmed', () {
      expect(normalizeWord(AppLanguage.en, ' apple '), 'APPLE');
      expect(normalizeWord(AppLanguage.en, 'CrAnE'), 'CRANE');
    });

    test('arabic uses the arabic normalizer', () {
      expect(normalizeWord(AppLanguage.ar, ' مدرسة '), 'مدرسه');
      expect(normalizeWord(AppLanguage.ar, 'أسبوع'), 'اسبوع');
    });
  });

  group('word shape', () {
    test('arabic and english shapes', () {
      expect(isWordShape(AppLanguage.ar, 'مدرسة'), isTrue);
      expect(isWordShape(AppLanguage.ar, 'مدر'), isFalse);
      expect(isWordShape(AppLanguage.en, 'apple'), isTrue);
      expect(isWordShape(AppLanguage.en, 'APPLE'), isTrue);
      expect(isWordShape(AppLanguage.en, 'APPLE1'), isFalse);
      expect(isWordShape(AppLanguage.en, 'APPL'), isFalse);
    });

    test('keyboard rows exist for both languages', () {
      expect(keyboardRowsFor(AppLanguage.ar).length, 3);
      expect(keyboardRowsFor(AppLanguage.en).length, 3);
      expect(keyboardRowsFor(AppLanguage.en).first.first, 'Q');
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

  group('evaluateNormalized complex duplicates', () {
    test('CRANE vs EERIE', () {
      final result = evaluateNormalized('CRANE', 'EERIE');
      expect(result, [
        LetterStatus.absent,
        LetterStatus.absent,
        LetterStatus.present,
        LetterStatus.absent,
        LetterStatus.correct,
      ]);
    });

    test('ALLEY vs LILAC keeps one L as correct and one as present', () {
      final result = evaluateNormalized('ALLEY', 'LILAC');
      expect(result, [
        LetterStatus.present,
        LetterStatus.absent,
        LetterStatus.correct,
        LetterStatus.present,
        LetterStatus.absent,
      ]);
    });

    test('APPLE vs PAPER spends each answer copy once', () {
      final result = evaluateNormalized('APPLE', 'PAPER');
      expect(result, [
        LetterStatus.present,
        LetterStatus.present,
        LetterStatus.correct,
        LetterStatus.present,
        LetterStatus.absent,
      ]);
    });

    test('LEVEL vs ELEVE', () {
      final result = evaluateNormalized('LEVEL', 'ELEVE');
      expect(result, [
        LetterStatus.present,
        LetterStatus.present,
        LetterStatus.present,
        LetterStatus.present,
        LetterStatus.absent,
      ]);
    });

    test('arabic duplicates: سلسلة vs سسسسل', () {
      final result = evaluateNormalized(normalizeArabic('سلسلة'), normalizeArabic('سسسسل'));
      expect(result, [
        LetterStatus.correct,
        LetterStatus.absent,
        LetterStatus.correct,
        LetterStatus.absent,
        LetterStatus.present,
      ]);
    });

    test('evaluateWord uses the right language normalizer', () {
      final result = evaluateWord(AppLanguage.en, 'apple', 'PAPER');
      expect(result, [
        LetterStatus.present,
        LetterStatus.present,
        LetterStatus.correct,
        LetterStatus.present,
        LetterStatus.absent,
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
      expect(composeGuess(answer: 'مدرسة', typed: 'سهم', lockedCount: 3), 'مدرسه');
    });

    test('composeWordGuess works for english', () {
      expect(lockedPrefixFor(AppLanguage.en, 'apple', 3), 'APP');
      expect(composeWordGuess(lang: AppLanguage.en, answer: 'apple', typed: 'le', lockedCount: 3), 'APPLE');
    });

    test('evaluateGuess always marks locked letters correct and ignores them in counting', () {
      final allRight = evaluateGuess('مدرسة', 'مدرسه', lockedCount: 3);
      expect(allRight, everyElement(LetterStatus.correct));

      final wrongTail = evaluateGuess('مدرسة', 'مدرمم', lockedCount: 3);
      expect(wrongTail.sublist(0, 3), everyElement(LetterStatus.correct));
      expect(wrongTail[3], LetterStatus.absent);
      expect(wrongTail[4], LetterStatus.absent);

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

  test('share text has emoji grid and app name', () {
    final text = buildShareText(
      puzzleNumber: 10,
      guesses: ['مدرسه'],
      answer: 'مدرسة',
      won: true,
    );
    expect(text.contains('$kAppName #10 1/6'), isTrue);
    expect(text.contains('🟩🟩🟩🟩🟩'), isTrue);
  });

  test('summary share text includes mode and score', () {
    final text = buildSummaryShareText(modeLabel: 'سرعة', score: 7, scoreLabel: 'أعلى نتيجة');
    expect(text.contains('سرعة'), isTrue);
    expect(text.contains('7'), isTrue);
  });
}
