import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wordgame/src/dictionary.dart';
import 'package:wordgame/src/game_logic.dart';
import 'package:wordgame/src/l10n.dart';

void main() {
  final v2 = jsonEncode({
    'version': 2,
    'words': [
      {'w': 'مدرسة', 'date': '2026-12-24'},
      {'w': 'جامعة'},
      {'w': 'سيارة'},
      {'w': 'طائرة'},
      {'w': 'حافلة'},
      {'w': 'مدينة'},
    ],
    'accepted': ['ساعات', 'كلمة', 'أصدقاء'],
    'en': {
      'words': ['APPLE', 'HOUSE', 'WATER', 'BREAD', 'CHAIR', 'TABLE'],
      'accepted': ['ABOUT', 'ALLEY', 'bad!', 'LONGER'],
    },
  });

  group('parseDictionariesJson', () {
    test('reads v2 arabic and english sections', () {
      final bundle = parseDictionariesJson(v2);
      expect(bundle.ar.answers.length, 6);
      expect(bundle.en.answers.length, 6);
      expect(bundle.ar.answers.first.word, 'مدرسة');
      expect(bundle.ar.answers.first.date, '2026-12-24');
      expect(bundle.en.answers.first.word, 'APPLE');
      expect(bundle.ar.accepted.contains('كلمه'), isFalse);
      expect(bundle.ar.accepted.contains('اصدقاء'), isFalse);
      expect(bundle.ar.accepted.contains('ساعات'), isTrue);
      expect(bundle.en.accepted.contains('ABOUT'), isTrue);
      expect(bundle.en.accepted.contains('BAD!'), isFalse);
      expect(bundle.en.accepted.contains('LONGER'), isFalse);
      expect(bundle.ar.isAcceptable('مدرسة'), isTrue);
      expect(bundle.ar.isAcceptable('مدرسه'), isTrue);
      expect(bundle.en.isAcceptable('apple'), isTrue);
      expect(bundle.en.isAcceptable('zzzzz'), isFalse);
    });

    test('assigns tiers by position (easy first)', () {
      final bundle = parseDictionariesJson(v2);
      expect(bundle.ar.answers.first.tier, 1);
      expect(bundle.ar.answers.last.tier, 3);
      expect(bundle.en.answers.first.tier, 1);
      expect(bundle.en.answers.last.tier, 3);
    });

    test('reads legacy v1 file and keeps fallback english', () {
      final fallback = parseDictionariesJson(v2);
      final v1 = jsonEncode({
        'version': 1,
        'words': ['حديقة', 'مكتبة', 'رسالة', 'حاسوب', 'طاولة'],
        'accepted': ['جميلة'],
      });
      final bundle = parseDictionariesJson(v1, fallback: fallback);
      expect(bundle.ar.answers.length, 5);
      expect(bundle.en.answers.length, 6);
      expect(bundle.en.answers.first.word, 'APPLE');
    });

    test('throws on empty data', () {
      expect(() => parseDictionariesJson(jsonEncode({'words': []})), throwsFormatException);
    });
  });

  group('daily word', () {
    test('uses the dated entry on its day', () {
      final bundle = parseDictionariesJson(v2);
      final word = bundle.ar.dailyWord(DateTime.utc(2026, 12, 24, 23, 30));
      expect(word, 'مدرسة');
    });

    test('is deterministic for other dates', () {
      final bundle = parseDictionariesJson(v2);
      final a = bundle.ar.dailyWord(DateTime.utc(2026, 12, 26));
      final b = bundle.ar.dailyWord(DateTime.utc(2026, 12, 26, 18));
      expect(a, isNotNull);
      expect(a, b);
      final en1 = bundle.en.dailyWord(DateTime.utc(2026, 12, 24));
      final en2 = bundle.en.dailyWord(DateTime.utc(2026, 12, 24));
      expect(en1, en2);
    });
  });

  group('random word', () {
    test('excludes recent words and respects tiers', () {
      final bundle = parseDictionariesJson(v2);
      final rng = Random(7);
      final exclude = {
        for (final e in bundle.ar.answers) normalizeWord(AppLanguage.ar, e.word),
      };
      final w = bundle.ar.randomWord(minTier: 1, maxTier: 1, rng: rng, exclude: exclude);
      expect(w, isNotEmpty);
      final one = normalizeWord(AppLanguage.ar, bundle.ar.answers.first.word);
      for (var i = 0; i < 10; i++) {
        final pick = bundle.ar.randomWord(minTier: 1, maxTier: 1, rng: rng, exclude: {one});
        expect(normalizeWord(AppLanguage.ar, pick), isNot(one));
      }
    });
  });
}
