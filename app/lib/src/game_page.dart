import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'about_page.dart';
import 'ads.dart';
import 'game_logic.dart';
import 'sounds.dart';
import 'stats_store.dart';
import 'theme.dart';
import 'update_service.dart';
import 'words_repository.dart';

class GamePage extends StatefulWidget {
  final GameStore store;
  final ValueNotifier<AppThemeId> themeId;
  const GamePage({super.key, required this.store, required this.themeId});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with WidgetsBindingObserver {
  final SoundManager _sounds = SoundManager();
  String _answer = '';
  List<String> _guesses = [];
  String _current = '';
  bool _loading = true;
  bool _finished = false;
  bool _won = false;
  bool _resultShown = false;
  bool _soundOn = true;
  GameStats _stats = GameStats.empty();
  int _puzzleNumber = 1;
  String _dayKey = '';
  int _hintsUsed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    InterstitialAdManager.instance.preload();
    _init();
    Future<void>.delayed(const Duration(milliseconds: 800), () {
      if (mounted) unawaited(_checkForUpdate(manual: false));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sounds.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _dayKey.isNotEmpty) {
      if (dateKey(DateTime.now()) != _dayKey) {
        _startDay();
      }
    }
  }

  Future<void> _init() async {
    _stats = await widget.store.loadStats();
    final soundOn = await widget.store.loadSoundOn();
    _soundOn = soundOn;
    _sounds.enabled = soundOn;
    await _startDay();
    final remote = await WordsRepository.fetchRemote();
    if (!mounted || remote == null) return;
    final hasGuesses = _guesses.isNotEmpty;
    final newAnswer = wordForDate(remote, DateTime.now());
    if (!mounted) return;
    setState(() {
      if (!hasGuesses && !_finished && newAnswer != null && newAnswer.isNotEmpty) {
        _answer = newAnswer;
      }
    });
  }

  Future<void> _startDay() async {
    final now = DateTime.now();
    final dayKey = dateKey(now);
    final words = await WordsRepository.loadInitial();
    final answer = wordForDate(words, now) ?? '';
    final guesses = await widget.store.loadGuesses(dayKey);
    final hints = await widget.store.loadHints(dayKey);
    final normalizedAnswer = normalizeArabic(answer);
    final won = guesses.isNotEmpty && normalizeArabic(guesses.last) == normalizedAnswer;
    final finished = won || guesses.length >= kMaxAttempts;
    if (!mounted) return;
    setState(() {
      _dayKey = dayKey;
      _puzzleNumber = puzzleNumberFor(now);
      _answer = answer;
      _guesses = guesses;
      _current = '';
      _hintsUsed = hints.clamp(0, kMaxHints).toInt();
      _finished = finished;
      _won = won;
      _resultShown = finished;
      _loading = false;
    });
  }

  AppPalette get _palette => paletteFor(widget.themeId.value);

  int get _lockedCount => lockedCountFor(_hintsUsed);

  void _toast(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center),
        duration: const Duration(milliseconds: 1500),
      ),
    );
  }

  void _onKey(String letter) {
    if (_finished || _loading) return;
    if (_current.length >= kWordLength - _lockedCount) return;
    _sounds.tap();
    setState(() => _current = _current + letter);
  }

  void _useHint() {
    if (_finished || _loading || _answer.isEmpty) return;
    if (_lockedCount >= kWordLength || _hintsUsed >= kMaxHints) {
      _toast('الكلمة مثبتة كلها، اضغط إدخال');
      return;
    }
    final nextHints = (_hintsUsed + 1).clamp(0, kMaxHints).toInt();
    final nextLocked = lockedCountFor(nextHints);
    var typed = _current;
    if (typed.isNotEmpty) {
      // الحرف اللي كان في أول خانة اتثبت خلاص، فباقي الكتابة بتزحلق مكانها
      typed = typed.substring(1);
    }
    final maxTyped = kWordLength - nextLocked;
    if (typed.length > maxTyped) {
      typed = typed.substring(0, maxTyped);
    }
    _sounds.tap();
    setState(() {
      _hintsUsed = nextHints;
      _current = typed;
    });
    widget.store.saveHints(_dayKey, nextHints);
    _toast('اتثبّت الحرف رقم $nextLocked 💡');
  }

  void _onBackspace() {
    if (_finished || _loading || _current.isEmpty) return;
    _sounds.tap();
    setState(() => _current = _current.substring(0, _current.length - 1));
  }

  Future<void> _onEnter() async {
    if (_finished || _loading) return;
    final needed = kWordLength - _lockedCount;
    if (_current.length < needed) {
      _toast('كمّل الحروف الفاضية');
      return;
    }
    final guess = composeGuess(answer: _answer, typed: _current, lockedCount: _lockedCount);
    final normGuess = normalizeArabic(guess);
    if (normGuess.length < kWordLength) {
      _toast('الكلمة لازم 5 حروف');
      return;
    }

    final result = evaluateGuess(_answer, guess);
    final won = result.every((s) => s == LetterStatus.correct);
    final guesses = <String>[..._guesses, guess];
    final finished = won || guesses.length >= kMaxAttempts;

    if (won) {
      _sounds.win();
    } else if (finished) {
      _sounds.lose();
    } else if (result.any((s) => s != LetterStatus.absent)) {
      _sounds.correct();
    } else {
      _sounds.wrong();
    }

    setState(() {
      _guesses = guesses;
      _current = '';
      _finished = finished;
      _won = won;
    });
    await widget.store.saveGuesses(_dayKey, guesses);

    if (finished) {
      final updated = await widget.store.recordFinished(
        _dayKey,
        won: won,
        attempts: guesses.length,
      );
      if (mounted) {
        setState(() => _stats = updated);
      }
      InterstitialAdManager.instance.onRoundFinished();
      Future<void>.delayed(const Duration(milliseconds: 950), () async {
        if (mounted && !_resultShown) {
          _resultShown = true;
          await _showResultDialog();
          if (mounted) {
            await InterstitialAdManager.instance.showIfAllowed();
          }
        }
      });
    }
  }

  Map<String, LetterStatus> _keyStatus() {
    final map = <String, LetterStatus>{};
    for (final guess in _guesses) {
      final statuses = evaluateGuess(_answer, guess);
      final letters = normalizeArabic(guess).split('');
      for (var i = 0; i < letters.length && i < statuses.length; i++) {
        final current = map[letters[i]];
        if (current == null || _rank(statuses[i]) > _rank(current)) {
          map[letters[i]] = statuses[i];
        }
      }
    }
    return map;
  }

  int _rank(LetterStatus status) {
    switch (status) {
      case LetterStatus.correct:
        return 3;
      case LetterStatus.present:
        return 2;
      case LetterStatus.absent:
        return 1;
      case LetterStatus.unknown:
        return 0;
    }
  }

  Future<void> _shareResult() async {
    if (_answer.isEmpty) return;
    if (_guesses.isEmpty) {
      _toast('جرّب محاولة الأول وبعدين شارك النتيجة');
      return;
    }
    final text = buildShareText(
      puzzleNumber: _puzzleNumber,
      guesses: _guesses,
      answer: _answer,
      won: _won,
    );
    try {
      await Share.share(text);
    } catch (_) {
      if (mounted) _toast('المشاركة مش متاحة على الجهاز');
    }
  }

  void _selectTheme(AppThemeId id) {
    widget.themeId.value = id;
    widget.store.saveThemeId(id.name);
  }

  Future<void> _setSound(bool on) async {
    setState(() => _soundOn = on);
    _sounds.enabled = on;
    await widget.store.saveSoundOn(on);
    if (on) {
      _sounds.tap();
    }
  }

  Future<void> _checkForUpdate({required bool manual}) async {
    if (manual) _toast('بتحقق من التحديثات...');
    final update = await UpdateService.checkForUpdate();
    if (!mounted) return;
    if (update == null) {
      if (manual) _toast('انت على آخر إصدار ($kAppVersion)');
      return;
    }
    if (!manual) {
      final skipped = await widget.store.loadSkippedUpdate();
      if (!mounted) return;
      if (skipped == '${update.tag}|${dateKey(DateTime.now())}') return;
    }
    await _showUpdateDialog(update);
  }

  Future<void> _openUpdateLink(String url) async {
    try {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && mounted) _toast('مش عارف أفتح الرابط');
    } catch (_) {
      if (mounted) _toast('مش عارف أفتح الرابط');
    }
  }

  Future<void> _showUpdateDialog(AppUpdate update) async {
    final palette = _palette;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        var busy = false;
        String? status;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> downloadAndInstall() async {
              if (update.apkUrl == null) {
                Navigator.pop(ctx);
                await _openUpdateLink(update.releaseUrl);
                return;
              }
              setDialogState(() {
                busy = true;
                status = 'بيحمّل التحديث... 0%';
              });
              try {
                final path = await UpdateService.downloadApk(
                  update,
                  onProgress: (p) {
                    if (!mounted) return;
                    setDialogState(() => status = 'بيحمّل التحديث... ${(p * 100).round()}%');
                  },
                );
                if (!mounted) return;
                setDialogState(() => status = 'بيفتح مثبت الأندرويد...');
                final error = await UpdateService.installApk(path);
                if (!mounted) return;
                if (error.isNotEmpty) {
                  setDialogState(() {
                    busy = false;
                    status = error;
                  });
                } else if (ctx.mounted) {
                  Navigator.pop(ctx);
                }
              } catch (_) {
                if (!mounted) return;
                setDialogState(() {
                  busy = false;
                  status = 'مش عارف أحمّل التحديث دلوقتي — جرّب تاني';
                });
              }
            }

            return AlertDialog(
              title: const Text('فيه تحديث جديد 🎉', textAlign: TextAlign.center),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('الإصدار الجديد ${update.version} (عندك $kAppVersion)'),
                    if (update.notes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(update.notes, textAlign: TextAlign.center),
                    ],
                    if (status != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        status!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.correct,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: busy
                      ? null
                      : () {
                          widget.store.saveSkippedUpdate(
                            '${update.tag}|${dateKey(DateTime.now())}',
                          );
                          Navigator.pop(ctx);
                        },
                  child: const Text('بعدين'),
                ),
                ElevatedButton(
                  onPressed: busy ? null : downloadAndInstall,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.accentText,
                  ),
                  child: Text(update.apkUrl == null ? 'افتح صفحة التحميل' : 'حمّل وثبّت'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final palette = paletteFor(widget.themeId.value);
            return Container(
              decoration: BoxDecoration(
                color: palette.sheetBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.barEmpty,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'الثيم',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: palette.dark ? Colors.white : palette.title,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final option in kPalettes)
                        _ThemeOption(
                          palette: option,
                          selected: option.id == widget.themeId.value,
                          sheetPalette: palette,
                          onTap: () {
                            setSheetState(() {});
                            _selectTheme(option.id);
                          },
                        ),
                      const SizedBox(height: 6),
                      Divider(color: palette.barEmpty),
                      SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        secondary: Icon(
                          _soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                          color: palette.correct,
                        ),
                        title: Text(
                          'الأصوات',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: palette.dark ? Colors.white : palette.title,
                          ),
                        ),
                        subtitle: Text(
                          _soundOn ? 'نقرة الحرف + صح/غلط + فوز/خسارة' : 'الصوت مقفول',
                          style: TextStyle(fontSize: 12, color: palette.subtitle),
                        ),
                        value: _soundOn,
                        activeColor: palette.accent,
                        onChanged: (value) {
                          setSheetState(() {});
                          _setSound(value);
                        },
                      ),
                      Divider(color: palette.barEmpty),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.system_update_rounded,
                        label: 'التحقق من التحديثات',
                        onTap: () {
                          Navigator.pop(ctx);
                          _checkForUpdate(manual: true);
                        },
                      ),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.bar_chart_rounded,
                        label: 'الإحصائيات',
                        onTap: () {
                          Navigator.pop(ctx);
                          _showStatsDialog();
                        },
                      ),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.menu_book_rounded,
                        label: 'طريقة اللعب',
                        onTap: () {
                          Navigator.pop(ctx);
                          _showHelpDialog();
                        },
                      ),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.person_rounded,
                        label: 'عن المصمم',
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AboutPage(themeId: widget.themeId),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showResultDialog() async {
    if (!mounted || !_finished || _answer.isEmpty) return;
    final palette = _palette;
    final emojiLines = _guesses
        .map((g) => evaluateGuess(_answer, g).map((s) => kStatusEmoji[s] ?? '⬜').join())
        .join('\n');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_won ? 'برافو! 🎉' : 'خيرها في غيرها', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('الكلمة كانت'),
            const SizedBox(height: 4),
            Text(
              _answer,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: 6,
                color: palette.correct,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _won
                  ? 'خمّنتها في ${_guesses.length} من $kMaxAttempts محاولات'
                  : 'المحاولات خلصت النهارده — كلمة جديدة بكرة',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: palette.panel,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                emojiLines,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, height: 0.95),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _shareResult,
                icon: const Icon(Icons.share_rounded),
                label: const Text('شارك النتيجة'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.accentText,
                  minimumSize: const Size(0, 48),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('تمام', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _showStatsDialog() {
    final palette = _palette;
    final total = _stats.played;
    final winPct = total == 0 ? 0 : ((_stats.wins / total) * 100).round();
    final dist = List<int>.from(_stats.distribution);
    while (dist.length < kMaxAttempts) {
      dist.add(0);
    }
    final maxDist = dist.fold<int>(0, (prev, item) => item > prev ? item : prev);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إحصائياتك', textAlign: TextAlign.center),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _StatBox(palette: palette, value: '$total', label: 'لعبت'),
                  _StatBox(palette: palette, value: '$winPct%', label: 'فوز'),
                  _StatBox(palette: palette, value: '${_stats.currentStreak}', label: 'سلسلة'),
                  _StatBox(palette: palette, value: '${_stats.maxStreak}', label: 'أطول سلسلة'),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'توزيع المحاولات',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: palette.dark ? Colors.white : palette.title,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < kMaxAttempts; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        child: Text(
                          '${i + 1}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (c, constraints) {
                            final frac = maxDist == 0 ? 0.0 : dist[i] / maxDist;
                            final width = 34 + (constraints.maxWidth - 34) * frac * 0.92;
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Container(
                                width: width,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: dist[i] == 0 ? palette.barEmpty : palette.correct,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${dist[i]}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: dist[i] == 0 ? palette.subtitle : palette.correctText,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('تمام', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog() {
    final palette = _palette;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('طريقة اللعب', textAlign: TextAlign.center),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('خمّن كلمة اليوم في $kMaxAttempts محاولات. كل كلمة 5 حروف، وأول $kFixedPrefix حروف مثبتة من البداية.'),
              const SizedBox(height: 10),
              _HelpRow(color: palette.correct, text: 'الحرف في مكانه الصح'),
              _HelpRow(color: palette.present, text: 'الحرف موجود في الكلمة بس في مكان تاني'),
              _HelpRow(color: palette.absent, text: 'الحرف مش موجود في الكلمة'),
              const SizedBox(height: 10),
              const Text('زر «تلميح 💡» بيثبّت الحرف اللي بعده صح — تلميحين في الجولة خلاص والباقي انت تخمنه.'),
              const SizedBox(height: 10),
              const Text('كلمة جديدة كل يوم — تقدر تشارك نتيجتك مع صحابك من غير ما تفضح الكلمة.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('تمام', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(AppPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'الإعدادات',
            onPressed: _openSettings,
            icon: Icon(Icons.settings_rounded, color: palette.icon),
          ),
          Expanded(
            child: Text(
              kAppName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                color: palette.title,
              ),
            ),
          ),
          IconButton(
            tooltip: 'مشاركة النتيجة',
            onPressed: _shareResult,
            icon: Icon(Icons.share_rounded, color: palette.icon),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusLine(AppPalette palette) {
    final used = _guesses.length;
    final attemptNo = (_guesses.length + 1).clamp(1, kMaxAttempts);
    final String line;
    if (_finished) {
      line = _won
          ? 'خلصتها في $used ${used == 1 ? 'محاولة' : 'محاولات'}'
          : 'المحاولات خلصت النهارده';
    } else {
      line = 'محاولة $attemptNo من $kMaxAttempts';
    }
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      child: Column(
        children: [
          Text(
            line,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: palette.subtitle,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(kMaxAttempts, (i) {
              final filled = i < used;
              final color = filled
                  ? (_finished && _won && i == used - 1 ? palette.correct : palette.present)
                  : palette.barEmpty;
              return Container(
                width: 16,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBoard(AppPalette palette) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 6.0;
        final byWidth = (constraints.maxWidth - gap * 10 - 16) / kWordLength;
        final byHeight = (constraints.maxHeight - gap * 12 - 12) / kMaxAttempts;
        final size = math.min(byWidth, byHeight).clamp(30.0, 64.0).toDouble();
        final rows = <Widget>[];
        for (var r = 0; r < kMaxAttempts; r++) {
          String letters = '';
          List<LetterStatus>? statuses;
          var locked = 0;
          if (r < _guesses.length) {
            letters = _guesses[r];
            statuses = evaluateGuess(_answer, letters);
          } else if (r == _guesses.length && !_finished) {
            locked = _lockedCount;
            letters = fixedPrefixOf(_answer, locked) + _current;
          }
          final String rowLetters = letters;
          final List<LetterStatus>? rowStatuses = statuses;
          final int rowLocked = locked;
          rows.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: gap / 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(kWordLength, (i) {
                  final letter = i < rowLetters.length ? rowLetters[i] : '';
                  final status = (rowStatuses != null && i < rowStatuses.length)
                      ? rowStatuses[i]
                      : LetterStatus.unknown;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: gap / 2),
                    child: _LetterTile(
                      key: ValueKey<String>('tile_${r}_$i'),
                      letter: letter,
                      status: status,
                      locked: rowLocked > 0 && i < rowLocked,
                      size: size,
                      palette: palette,
                    ),
                  );
                }),
              ),
            ),
          );
        }
        return Column(mainAxisSize: MainAxisSize.min, children: rows);
      },
    );
  }

  Widget _buildKeyboard(AppPalette palette) {
    final keyStatus = _keyStatus();
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in kKeyboardRows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.5, horizontal: 2),
              child: Row(
                children: [
                  for (final letter in row)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: _KeyButton(
                          palette: palette,
                          label: letter,
                          status: keyStatus[normalizeArabic(letter)] ?? LetterStatus.unknown,
                          onTap: () => _onKey(letter),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.5, horizontal: 2),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: _KeyButton(
                      palette: palette,
                      icon: Icons.backspace_outlined,
                      muted: true,
                      onTap: _onBackspace,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: _KeyButton(
                      palette: palette,
                      label: 'تلميح 💡',
                      wide: true,
                      muted: _lockedCount >= kWordLength,
                      onTap: _useHint,
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: _KeyButton(
                      palette: palette,
                      label: 'إدخال',
                      wide: true,
                      onTap: _onEnter,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinishedBar(AppPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _shareResult,
              icon: const Icon(Icons.share_rounded),
              label: const Text('شارك النتيجة'),
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.accentText,
                minimumSize: const Size(0, 52),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            onPressed: _showStatsDialog,
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.icon,
              side: BorderSide(color: palette.cardBorder),
              minimumSize: const Size(0, 52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('إحصائيات', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeId>(
      valueListenable: widget.themeId,
      builder: (context, id, _) {
        final palette = paletteFor(id);
        return Container(
          decoration: BoxDecoration(gradient: palette.gradient),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: _loading
                  ? Center(child: CircularProgressIndicator(color: palette.accent))
                  : Column(
                      children: [
                        _buildHeader(palette),
                        _buildStatusLine(palette),
                        Expanded(child: Center(child: _buildBoard(palette))),
                        if (_finished) _buildFinishedBar(palette) else _buildKeyboard(palette),
                        const GameBannerAd(),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _LetterTile extends StatelessWidget {
  final String letter;
  final LetterStatus status;
  final bool locked;
  final double size;
  final AppPalette palette;
  const _LetterTile({
    super.key,
    required this.letter,
    required this.status,
    this.locked = false,
    required this.size,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final hasLetter = letter.isNotEmpty;
    Color bg = palette.correct;
    Color border = palette.correct;
    Color fg = palette.correctText;
    switch (status) {
      case LetterStatus.correct:
        bg = palette.correct;
        border = palette.correct;
        fg = palette.correctText;
        break;
      case LetterStatus.present:
        bg = palette.present;
        border = palette.present;
        fg = palette.presentText;
        break;
      case LetterStatus.absent:
        bg = palette.absent;
        border = palette.absent;
        fg = palette.absentText;
        break;
      case LetterStatus.unknown:
        bg = palette.tileEmpty;
        border = hasLetter ? palette.tileBorderFilled : palette.tileBorderEmpty;
        fg = palette.tileText;
        if (locked) {
          bg = palette.correct.withOpacity(0.25);
          border = palette.correct;
          fg = palette.dark ? Colors.white : palette.title;
        }
        break;
    }
    final box = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: border,
          width: hasLetter && status == LetterStatus.unknown ? 2 : 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: hasLetter
          ? Text(
              letter,
              style: TextStyle(
                fontSize: size * 0.52,
                fontWeight: FontWeight.w900,
                color: fg,
                height: 1.05,
              ),
            )
          : null,
    );
    if (status == LetterStatus.unknown) return box;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOut,
      builder: (context, t, _) {
        final scale = ((t - 0.5).abs() * 2).clamp(0.08, 1.0).toDouble();
        return Transform.scale(scaleY: scale, child: box);
      },
    );
  }
}

class _KeyButton extends StatelessWidget {
  final AppPalette palette;
  final String? label;
  final IconData? icon;
  final LetterStatus status;
  final VoidCallback? onTap;
  final bool wide;
  final bool muted;

  const _KeyButton({
    required this.palette,
    this.label,
    this.icon,
    this.status = LetterStatus.unknown,
    this.onTap,
    this.wide = false,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg = palette.keyBg;
    Color fg = palette.keyText;
    switch (status) {
      case LetterStatus.correct:
        bg = palette.correct;
        fg = palette.correctText;
        break;
      case LetterStatus.present:
        bg = palette.present;
        fg = palette.presentText;
        break;
      case LetterStatus.absent:
        bg = palette.keyAbsentBg;
        fg = palette.keyAbsentText;
        break;
      case LetterStatus.unknown:
        if (muted) {
          bg = palette.keyMutedBg;
          fg = palette.keyMutedText;
        } else if (wide) {
          bg = palette.accent;
          fg = palette.accentText;
        } else {
          bg = palette.keyBg;
          fg = palette.keyText;
        }
        break;
    }
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          height: 54,
          child: Center(
            child: icon != null
                ? Icon(icon, size: 24, color: fg)
                : Text(
                    label ?? '',
                    style: TextStyle(
                      fontSize: wide ? 17 : 21,
                      fontWeight: FontWeight.w900,
                      color: fg,
                      height: 1.1,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final AppPalette palette;
  final AppPalette sheetPalette;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.palette,
    required this.sheetPalette,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? sheetPalette.accent.withOpacity(0.18) : sheetPalette.panel,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? sheetPalette.accent : sheetPalette.cardBorder,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    gradient: palette.gradient,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: palette.cardBorder),
                  ),
                ),
                const SizedBox(width: 10),
                _Dot(color: palette.correct),
                const SizedBox(width: 4),
                _Dot(color: palette.present),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        palette.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: sheetPalette.dark ? Colors.white : sheetPalette.title,
                        ),
                      ),
                      Text(
                        palette.tagline,
                        style: TextStyle(fontSize: 11, color: sheetPalette.subtitle),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: sheetPalette.accent, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.palette,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icon, color: palette.correct),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          color: palette.dark ? Colors.white : palette.title,
        ),
      ),
      trailing: Icon(Icons.chevron_left_rounded, color: palette.subtitle),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}

class _StatBox extends StatelessWidget {
  final AppPalette palette;
  final String value;
  final String label;
  const _StatBox({required this.palette, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: palette.correct,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: palette.subtitle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  final Color color;
  final String text;
  const _HelpRow({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
