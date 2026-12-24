import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// نسخة التطبيق الحالية —وقت البناء بتبدل بـ --dart-define=APP_VERSION=0.1.2
const String kAppVersion = String.fromEnvironment('APP_VERSION', defaultValue: '0.1.2');

const String kGithubRepo = 'mohamed-elhon/mg-wordgame';
const String kLatestReleaseUrl = 'https://api.github.com/repos/mohamed-elhon/mg-wordgame/releases/latest';

class AppUpdate {
  final String tag;
  final String version;
  final String releaseUrl;
  final String? apkUrl;
  final String notes;

  const AppUpdate({
    required this.tag,
    required this.version,
    required this.releaseUrl,
    required this.apkUrl,
    required this.notes,
  });
}

/// بيحول "v0.1.3" أو "0.1.3+4" لقائمة أرقام للمقارنة.
List<int> versionParts(String version) {
  final clean = version.trim().replaceAll(RegExp(r'^[vV]'), '');
  final main = clean.split('+').first.split('-').first;
  return main.split('.').map((p) => int.tryParse(p) ?? 0).toList();
}

/// هل [remote] أحدث من [current]؟
bool isNewerVersion(String remote, String current) {
  final a = versionParts(remote);
  final b = versionParts(current);
  final len = a.length > b.length ? a.length : b.length;
  for (var i = 0; i < len; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// يختار رابط الـAPK المخصص لـarm64 من أصول الـRelease، وإلا أول APK.
String? pickApkUrl(dynamic assets) {
  if (assets is! List) return null;
  String? fallback;
  for (final asset in assets) {
    if (asset is! Map) continue;
    final name = (asset['name'] ?? '').toString();
    final url = (asset['browser_download_url'] ?? '').toString();
    final lower = name.toLowerCase();
    if (!lower.endsWith('.apk') || url.isEmpty) continue;
    if (lower.contains('arm64') || lower.contains('aarch64')) return url;
    fallback ??= url;
  }
  return fallback;
}

class UpdateService {
  /// آخر إصدار منشور على GitHub، أو null لو مفيش نت أو الرد غلط.
  static Future<AppUpdate?> fetchLatest() async {
    final client = http.Client();
    try {
      final response = await client
          .get(
            Uri.parse(kLatestReleaseUrl),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'mg-wordgame',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map) return null;
      final tag = (data['tag_name'] ?? '').toString().trim();
      if (tag.isEmpty) return null;
      return AppUpdate(
        tag: tag,
        version: tag.replaceAll(RegExp(r'^[vV]'), ''),
        releaseUrl: (data['html_url'] ?? 'https://github.com/$kGithubRepo/releases').toString(),
        apkUrl: pickApkUrl(data['assets']),
        notes: (data['body'] ?? '').toString().trim(),
      );
    } catch (_) {
      // مفيش نت أو GitHub مش راد — اللعبة تكمل عادي
      return null;
    } finally {
      client.close();
    }
  }

  /// بيرجع التحديث لو فيه إصدار أحدث من [current]، وإلا null.
  static Future<AppUpdate?> checkForUpdate({String current = kAppVersion}) async {
    final latest = await fetchLatest();
    if (latest == null) return null;
    return isNewerVersion(latest.version, current) ? latest : null;
  }

  /// بينزّل الـAPK في كاش التطبيق ويرجع مساره.
  static Future<String> downloadApk(
    AppUpdate update, {
    void Function(double progress)? onProgress,
    http.Client? client,
  }) async {
    final url = update.apkUrl;
    if (url == null || url.isEmpty) {
      throw const HttpException('مفيش ملف APK في الإصدار الجديد');
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/update-${update.version}.apk');
    final c = client ?? http.Client();
    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await c.send(request).timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw HttpException('فشل تحميل التحديث (${response.statusCode})');
      }
      final total = response.contentLength ?? 0;
      sink = file.openWrite();
      var received = 0;
      await for (final chunk in response.stream.timeout(const Duration(seconds: 60))) {
        sink.add(chunk);
        received += chunk.length;
        if (onProgress != null && total > 0) {
          onProgress((received / total).clamp(0.0, 1.0).toDouble());
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      return file.path;
    } finally {
      if (sink != null) {
        await sink.close();
      }
      if (client == null) {
        c.close();
      }
    }
  }

  /// بيفتح مثبت الأندرويد على ملف الـAPK. بيرجع رسالة خطأ بالعربي أو '' لو اتفتح.
  static Future<String> installApk(String path) async {
    final result = await OpenFilex.open(path, type: 'application/vnd.android.package-archive');
    if (result.type == ResultType.done) return '';
    if (result.type == ResultType.permissionDenied) {
      return 'فعّل إذن «تثبيت تطبيقات غير معروفة» للتطبيق وبعدين جرّب تاني';
    }
    if (result.type == ResultType.fileNotFound) {
      return 'ملف التحديث مش موجود، جرّب تحمّله تاني';
    }
    return result.message.isNotEmpty ? result.message : 'مش عارف أفتح مثبت الأندرويد';
  }
}
