import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'game_logic.dart';
import 'l10n.dart';

/// نفس رابط الكلمات القديم على Cloudflare Pages (يتغير وقت البناء بـ --dart-define=WORDS_URL=...).
const String kWordsUrl = String.fromEnvironment(
  'WORDS_URL',
  defaultValue: 'https://mg-wordgame.pages.dev/words.json',
);

class WordEntry {
  final String word;
  final String? date;
  final int tier;
  const WordEntry(this.word, this.date, this.tier);
}

class LanguageDictionary {
  final AppLanguage lang;
  final List<WordEntry> answers;
  final Set<String> accepted;

  const LanguageDictionary({
    required this.lang,
    required this.answers,
    required this.accepted,
  });

  bool isAcceptable(String word) {
    final w = normalizeWord(lang, word);
    if (accepted.contains(w)) return true;
    for (final e in answers) {
      if (normalizeWord(lang, e.word) == w) return true;
    }
    return false;
  }

  /// كلمة تحدّي اليوم بتوقيت UTC: لو فيه كلمة بتاريخ اليوم استخدمها،
  /// وإلا اختار من القائمة بترتيب اليوم (نفس الرابط/التنسيق القديم).
  String? dailyWord(DateTime utcDate) {
    if (answers.isEmpty) return null;
    final day = DateTime.utc(utcDate.year, utcDate.month, utcDate.day);
    final key = dateKey(day);
    for (final e in answers) {
      if (e.date == key) return e.word;
    }
    final days = day.difference(DateTime.utc(2026, 1, 1)).inDays;
    final idx = ((days % answers.length) + answers.length) % answers.length;
    return answers[idx].word;
  }

  /// كلمة عشوائية داخل نطاق الصعوبة، مع استبعاد الكلمات اللي جت قريب.
  String randomWord({
    required int minTier,
    required int maxTier,
    required Random rng,
    Set<String> exclude = const <String>{},
  }) {
    if (answers.isEmpty) return '';
    final inTier = <WordEntry>[];
    for (final e in answers) {
      if (e.tier >= minTier && e.tier <= maxTier) inTier.add(e);
    }
    final pool = inTier.isNotEmpty ? inTier : answers;
    final fresh = <WordEntry>[];
    for (final e in pool) {
      if (!exclude.contains(normalizeWord(lang, e.word))) fresh.add(e);
    }
    final source = fresh.isNotEmpty ? fresh : pool;
    return source[rng.nextInt(source.length)].word;
  }

  /// تكرار كل حرف في الإجابات (مفيد لتحسين التلميحات لاحقًا).
  Map<String, int> letterFrequency() {
    final freq = <String, int>{};
    for (final e in answers) {
      final w = normalizeWord(lang, e.word);
      for (final ch in w.split('')) {
        freq[ch] = (freq[ch] ?? 0) + 1;
      }
    }
    return freq;
  }
}

class DictionaryBundle {
  final LanguageDictionary ar;
  final LanguageDictionary en;

  const DictionaryBundle({required this.ar, required this.en});

  LanguageDictionary forLanguage(AppLanguage lang) =>
      lang == AppLanguage.ar ? ar : en;
}

int _tierForIndex(int index, int total) {
  if (total <= 0) return 2;
  if (index < total / 3) return 1;
  if (index < (total * 2) / 3) return 2;
  return 3;
}

List<WordEntry> _parseAnswers(dynamic list, AppLanguage lang) {
  if (list is! List) return <WordEntry>[];
  final parsed = <WordEntry>[];
  for (final item in list) {
    String? raw;
    String? date;
    int explicitTier = 0;
    if (item is String) {
      raw = item.trim();
    } else if (item is Map) {
      raw = (item['w'] ?? item['word'] ?? '').toString().trim();
      date = item['date']?.toString();
      final d = item['d'];
      if (d is num) explicitTier = d.toInt();
    }
    if (raw == null || raw.isEmpty) continue;
    final norm = normalizeWord(lang, raw);
    if (!isWordShapeNormalized(lang, norm)) continue;
    parsed.add(WordEntry(raw, date, explicitTier));
  }
  final total = parsed.length;
  for (var i = 0; i < parsed.length; i++) {
    final e = parsed[i];
    if (e.tier <= 0) {
      parsed[i] = WordEntry(e.word, e.date, _tierForIndex(i, total));
    }
  }
  return parsed;
}

Set<String> _parseAccepted(dynamic list, AppLanguage lang) {
  final out = <String>{};
  if (list is List) {
    for (final item in list) {
      final norm = normalizeWord(lang, item.toString().trim());
      if (isWordShapeNormalized(lang, norm)) out.add(norm);
    }
  }
  return out;
}

Map<String, dynamic>? _section(dynamic data, String key) {
  if (data is! Map) return null;
  final direct = data[key];
  if (direct is Map) return Map<String, dynamic>.from(direct);
  final languages = data['languages'];
  if (languages is Map) {
    final nested = languages[key];
    if (nested is Map) return Map<String, dynamic>.from(nested);
  }
  return null;
}

LanguageDictionary _buildLanguage({
  required AppLanguage lang,
  required dynamic section,
  LanguageDictionary? fallback,
}) {
  final answers = section is Map ? _parseAnswers(section['words'], lang) : <WordEntry>[];
  final accepted = section is Map ? _parseAccepted(section['accepted'], lang) : <String>{};
  if (answers.isEmpty) {
    if (fallback != null && fallback.answers.isNotEmpty) return fallback;
  }
  // كل الإجابات مقبولة كتخمين كمان.
  for (final e in answers) {
    accepted.add(normalizeWord(lang, e.word));
  }
  return LanguageDictionary(lang: lang, answers: answers, accepted: accepted);
}

/// يقرأ ملف القواميس بصيغة v2 (عربي في الجذر + قسم en) أو v1 القديمة.
DictionaryBundle parseDictionariesJson(String body, {DictionaryBundle? fallback}) {
  final dynamic data = jsonDecode(body);
  if (data is! Map) {
    throw const FormatException('words json must be an object');
  }
  final arSection = _section(data, 'ar') ?? Map<String, dynamic>.from(data);
  final enSection = _section(data, 'en');
  final ar = _buildLanguage(
    lang: AppLanguage.ar,
    section: arSection,
    fallback: fallback?.ar,
  );
  final en = _buildLanguage(
    lang: AppLanguage.en,
    section: enSection,
    fallback: fallback?.en,
  );
  if (ar.answers.isEmpty && en.answers.isEmpty) {
    throw const FormatException('empty dictionaries');
  }
  return DictionaryBundle(ar: ar, en: en);
}

DictionaryBundle _builtinBundle() {
  const arWords = ['مدرسة', 'جامعة', 'سيارة', 'طائرة', 'حديقة', 'مكتبة', 'رسالة', 'حاسوب'];
  const enWords = ['APPLE', 'HOUSE', 'WATER', 'BREAD', 'CHAIR', 'TABLE', 'GREEN', 'LIGHT'];
  final arEntries = <WordEntry>[];
  for (var i = 0; i < arWords.length; i++) {
    arEntries.add(WordEntry(arWords[i], null, _tierForIndex(i, arWords.length)));
  }
  final enEntries = <WordEntry>[];
  for (var i = 0; i < enWords.length; i++) {
    enEntries.add(WordEntry(enWords[i], null, _tierForIndex(i, enWords.length)));
  }
  return DictionaryBundle(
    ar: LanguageDictionary(
      lang: AppLanguage.ar,
      answers: arEntries,
      accepted: arEntries.map((e) => normalizeWord(AppLanguage.ar, e.word)).toSet(),
    ),
    en: LanguageDictionary(
      lang: AppLanguage.en,
      answers: enEntries,
      accepted: enEntries.map((e) => normalizeWord(AppLanguage.en, e.word)).toSet(),
    ),
  );
}

class DictionaryRepository {
  static DictionaryBundle? _cached;

  /// الملف المدمج في التطبيق (offline) فورًا.
  static Future<DictionaryBundle> loadBundled() async {
    final cached = _cached;
    if (cached != null) return cached;
    try {
      final raw = await rootBundle.loadString('assets/words.json');
      final parsed = parseDictionariesJson(raw);
      _cached = parsed;
      return parsed;
    } catch (_) {
      final builtin = _builtinBundle();
      _cached = builtin;
      return builtin;
    }
  }

  /// أحدث نسخة من Cloudflare؛ لو فشلت يرجع null ونكمل بالنسخة المدمجة.
  static Future<DictionaryBundle?> fetchRemote() async {
    try {
      final response = await http
          .get(Uri.parse(kWordsUrl))
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final parsed = parseDictionariesJson(
          utf8.decode(response.bodyBytes),
          fallback: _cached,
        );
        _cached = parsed;
        return parsed;
      }
    } catch (_) {
      // مفيش نت أو الملف القديم v1 بدون en — نكمل بالنسخة المحلية
    }
    return null;
  }
}
