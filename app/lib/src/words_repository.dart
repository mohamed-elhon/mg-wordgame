import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'game_logic.dart';

/// رابط الكلمات على Cloudflare Pages (يتغير وقت البناء بـ --dart-define=WORDS_URL=...)
const String kWordsUrl = String.fromEnvironment(
  'WORDS_URL',
  defaultValue: 'https://mg-wordgame.pages.dev/words.json',
);

class WordEntry {
  final String word;
  final String? date;
  const WordEntry(this.word, this.date);
}

class WordsData {
  final List<WordEntry> entries;
  final Set<String> accepted;
  const WordsData({required this.entries, required this.accepted});
}

/// قائمة احتياطية مدمجة في التطبيق لو الملف المحلي والرابط الاتنين مش متاحين.
const List<String> _builtinWords = [
  'مدرسة', 'جامعة', 'سيارة', 'طائرة', 'حافلة', 'مدينة', 'ثانية', 'أسبوع',
  'تفاحة', 'زيتون', 'عصفور', 'حمامة', 'صديقة', 'عائلة', 'أطفال', 'بطولة',
  'حديقة', 'سينما', 'تذكرة', 'جزيرة', 'مهندس', 'معلمة', 'رسالة', 'مكتبة',
  'تطبيق', 'طاولة', 'حاسوب', 'رياضة', 'قانون', 'محكمة', 'مفتاح', 'مصباح',
];

WordEntry? _parseEntry(dynamic item) {
  if (item is String) {
    final w = item.trim();
    if (!isArabicWordShape(w)) return null;
    return WordEntry(w, null);
  }
  if (item is Map) {
    final raw = (item['w'] ?? item['word'] ?? '').toString().trim();
    final date = item['date']?.toString();
    if (!isArabicWordShape(raw)) return null;
    return WordEntry(raw, date);
  }
  return null;
}

WordsData _parseJson(String body) {
  final dynamic data = jsonDecode(body);
  final entries = <WordEntry>[];
  final accepted = <String>{};

  void addEntry(dynamic item) {
    final entry = _parseEntry(item);
    if (entry != null) {
      entries.add(entry);
      accepted.add(normalizeArabic(entry.word));
    }
  }

  if (data is Map) {
    final list = data['words'];
    if (list is List) {
      for (final item in list) {
        addEntry(item);
      }
    }
    final extra = data['accepted'];
    if (extra is List) {
      for (final item in extra) {
        final w = normalizeArabic(item.toString().trim());
        if (w.length == kWordLength) accepted.add(w);
      }
    }
  } else if (data is List) {
    for (final item in data) {
      addEntry(item);
    }
  }

  if (entries.isEmpty) {
    throw const FormatException('قائمة الكلمات فاضية');
  }
  return WordsData(entries: entries, accepted: accepted);
}

class WordsRepository {
  static WordsData? _cached;

  /// الملف المدمج في التطبيق فوراً، وبعده القائمة الاحتياطية.
  static Future<WordsData> loadInitial() async {
    if (_cached != null) return _cached!;
    try {
      final raw = await rootBundle.loadString('assets/words.json');
      final data = _parseJson(raw);
      _cached = data;
      return data;
    } catch (_) {
      // نكمل على القائمة المدمجة
    }
    final entries = _builtinWords.map((w) => WordEntry(w, null)).toList();
    final data = WordsData(
      entries: entries,
      accepted: entries.map((e) => normalizeArabic(e.word)).toSet(),
    );
    _cached = data;
    return data;
  }

  /// أحدث نسخة من Cloudflare؛ بيرجع null لو النت مش متاح أو الرد غلط.
  static Future<WordsData?> fetchRemote() async {
    try {
      final response = await http
          .get(Uri.parse(kWordsUrl))
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = _parseJson(utf8.decode(response.bodyBytes));
        _cached = data;
        return data;
      }
    } catch (_) {
      // نت مش متاح أو رابط غلط — نكمل بالنسخة المحلية
    }
    return null;
  }
}

/// كلمة اليوم: لو فيه كلمة بتاريخ اليوم استخدمها، وإلا اختار من القائمة بترتيب اليوم.
String? wordForDate(WordsData data, DateTime date) {
  if (data.entries.isEmpty) return null;
  final key = dateKey(date);
  for (final entry in data.entries) {
    if (entry.date == key) return entry.word;
  }
  final days = DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(2026, 1, 1))
      .inDays;
  final count = data.entries.length;
  final idx = ((days % count) + count) % count;
  return data.entries[idx].word;
}
