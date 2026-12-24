import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordgame/src/l10n.dart';
import 'package:wordgame/src/modes.dart';
import 'package:wordgame/src/stats_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('language and name persist', () async {
    final store = GameStore();
    expect(await store.loadLanguage(), AppLanguage.ar);
    await store.saveLanguage(AppLanguage.en);
    expect(await store.loadLanguage(), AppLanguage.en);
    await store.savePlayerName('  محمد  ');
    expect(await store.loadPlayerName(), 'محمد');
    final id = await store.loadDeviceId();
    expect(id.length, 32);
    expect(await store.loadDeviceId(), id);
  });

  test('classic best is fewest attempts and only on win', () async {
    final store = GameStore();
    final first = await store.recordRound(
      mode: GameMode.classic,
      lang: AppLanguage.ar,
      won: true,
      score: 0,
      attempts: 4,
      date: DateTime(2026, 12, 24),
    );
    expect(first.best, 4);
    expect(first.newBest, isTrue);

    final worse = await store.recordRound(
      mode: GameMode.classic,
      lang: AppLanguage.ar,
      won: true,
      score: 0,
      attempts: 6,
      date: DateTime(2026, 12, 24),
    );
    expect(worse.best, 4);
    expect(worse.newBest, isFalse);

    final better = await store.recordRound(
      mode: GameMode.classic,
      lang: AppLanguage.ar,
      won: true,
      score: 0,
      attempts: 2,
      date: DateTime(2026, 12, 24),
    );
    expect(better.best, 2);
    expect(better.newBest, isTrue);

    final lost = await store.recordRound(
      mode: GameMode.classic,
      lang: AppLanguage.ar,
      won: false,
      score: 0,
      attempts: 1,
      date: DateTime(2026, 12, 24),
    );
    expect(lost.best, 2);
    expect(lost.newBest, isFalse);
  });

  test('speed best is highest score per language', () async {
    final store = GameStore();
    final first = await store.recordRound(
      mode: GameMode.speed,
      lang: AppLanguage.en,
      won: true,
      score: 5,
      attempts: 0,
    );
    expect(first.best, 5);
    expect(first.newBest, isTrue);
    final second = await store.recordRound(
      mode: GameMode.speed,
      lang: AppLanguage.en,
      won: true,
      score: 9,
      attempts: 0,
    );
    expect(second.best, 9);
    expect(second.newBest, isTrue);
    final third = await store.recordRound(
      mode: GameMode.speed,
      lang: AppLanguage.en,
      won: true,
      score: 3,
      attempts: 0,
    );
    expect(third.best, 9);
    expect(third.newBest, isFalse);
    expect(await store.loadBest(GameMode.speed, AppLanguage.ar), 0);
    expect(await store.loadBest(GameMode.speed, AppLanguage.en), 9);
  });

  test('recent words are trimmed and move to the end', () async {
    final store = GameStore();
    for (var i = 0; i < 35; i++) {
      await store.pushRecentWord(AppLanguage.ar, 'كلمة$i');
    }
    var recent = await store.loadRecentWords(AppLanguage.ar);
    expect(recent.length, 30);
    await store.pushRecentWord(AppLanguage.ar, 'كلمة34');
    recent = await store.loadRecentWords(AppLanguage.ar);
    expect(recent.last, 'كلمة34');
    expect(recent.length, 30);
  });

  test('daily guesses and hints use the day key', () async {
    final store = GameStore();
    await store.saveGuesses('ar_2026-12-24', ['مدرسه']);
    await store.saveHints('ar_2026-12-24', 1);
    expect(await store.loadGuesses('ar_2026-12-24'), ['مدرسه']);
    expect(await store.loadHints('ar_2026-12-24'), 1);
    expect(await store.loadGuesses('ar_2026-12-25'), isEmpty);
  });
}
