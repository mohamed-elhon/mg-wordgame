import 'dart:convert';

import 'package:http/http.dart' as http;

/// رابط Cloudflare Worker للوحة الترتيب (يتغير وقت البناء بـ --dart-define=LEADERBOARD_URL=...).
const String kLeaderboardUrl = String.fromEnvironment(
  'LEADERBOARD_URL',
  defaultValue: 'https://mg-wordgame-api.mohamed-elhon.workers.dev',
);

class LeaderboardEntry {
  final String name;
  final int score;
  final String? updatedAt;

  const LeaderboardEntry({required this.name, required this.score, this.updatedAt});
}

/// موسم أسبوعي بصيغة ISO زي 2026-W52.
String seasonKeyFor(DateTime date) {
  final utc = DateTime.utc(date.year, date.month, date.day);
  final weekday = utc.weekday;
  final thursday = utc.add(Duration(days: 4 - weekday));
  final year = thursday.year;
  final firstJan = DateTime.utc(year, 1, 1);
  final dayOfYear = thursday.difference(firstJan).inDays;
  final week = (dayOfYear ~/ 7) + 1;
  return '$year-W${week.toString().padLeft(2, '0')}';
}

class LeaderboardService {
  static Future<bool> submitScore({
    required String name,
    required String mode,
    required String lang,
    required int score,
    required String deviceId,
    DateTime? date,
  }) async {
    if (kLeaderboardUrl.isEmpty || name.trim().isEmpty || score <= 0) return false;
    try {
      final response = await http
          .post(
            Uri.parse('$kLeaderboardUrl/api/score'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name.trim(),
              'mode': mode,
              'lang': lang,
              'score': score,
              'device': deviceId,
              'season': seasonKeyFor(date ?? DateTime.now()),
            }),
          )
          .timeout(const Duration(seconds: 8));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static Future<List<LeaderboardEntry>?> fetch({
    required String mode,
    required String lang,
    DateTime? date,
    int limit = 20,
  }) async {
    if (kLeaderboardUrl.isEmpty) return null;
    try {
      final season = seasonKeyFor(date ?? DateTime.now());
      final uri = Uri.parse('$kLeaderboardUrl/api/leaderboard').replace(
        queryParameters: {
          'mode': mode,
          'lang': lang,
          'season': season,
          'limit': '$limit',
        },
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final dynamic data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map) return null;
      final list = data['entries'];
      if (list is! List) return null;
      final out = <LeaderboardEntry>[];
      for (final item in list) {
        if (item is! Map) continue;
        out.add(LeaderboardEntry(
          name: (item['name'] ?? '').toString(),
          score: (item['score'] as num?)?.toInt() ?? 0,
          updatedAt: item['updated_at']?.toString(),
        ));
      }
      return out;
    } catch (_) {
      return null;
    }
  }
}
