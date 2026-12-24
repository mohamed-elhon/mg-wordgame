import 'package:flutter_test/flutter_test.dart';
import 'package:wordgame/src/update_service.dart';

void main() {
  group('isNewerVersion', () {
    test('compares dotted versions numerically', () {
      expect(isNewerVersion('0.1.2', '0.1.1'), isTrue);
      expect(isNewerVersion('0.2.0', '0.1.9'), isTrue);
      expect(isNewerVersion('1.0.0', '0.9.9'), isTrue);
      expect(isNewerVersion('0.1.1', '0.1.2'), isFalse);
      expect(isNewerVersion('0.1.2', '0.1.2'), isFalse);
      expect(isNewerVersion('0.10.0', '0.9.0'), isTrue);
    });

    test('ignores a leading v and build metadata', () {
      expect(isNewerVersion('v0.1.3', '0.1.2'), isTrue);
      expect(isNewerVersion('v0.1.2', '0.1.2+7'), isFalse);
      expect(isNewerVersion('V1.0', '0.9.9'), isTrue);
    });
  });

  group('pickApkUrl', () {
    test('prefers the arm64 apk', () {
      final assets = [
        {'name': 'app-release.apk', 'browser_download_url': 'https://example.com/app-release.apk'},
        {'name': 'app-arm64-v8a-release.apk', 'browser_download_url': 'https://example.com/arm64.apk'},
        {'name': 'app-armeabi-v7a-release.apk', 'browser_download_url': 'https://example.com/armv7.apk'},
      ];
      expect(pickApkUrl(assets), 'https://example.com/arm64.apk');
    });

    test('falls back to any apk and ignores other files', () {
      final assets = [
        {'name': 'notes.txt', 'browser_download_url': 'https://example.com/notes.txt'},
        {'name': 'app-release.apk', 'browser_download_url': 'https://example.com/app.apk'},
      ];
      expect(pickApkUrl(assets), 'https://example.com/app.apk');
      expect(pickApkUrl(const []), isNull);
    });
  });
}
