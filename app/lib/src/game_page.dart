import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:share_plus/share_plus.dart';

import 'about_page.dart';
import 'ads.dart';
import 'design_tokens.dart';
import 'dictionary.dart';
import 'exit_confirm.dart';
import 'game_logic.dart';
import 'l10n.dart';
import 'leaderboard_service.dart';
import 'modes.dart';
import 'panels.dart';
import 'progress.dart';
import 'result_screen.dart';
import 'sounds.dart';
import 'social.dart';
import 'stats_store.dart';
import 'theme.dart';
import 'tiles.dart';
import 'translations.dart';

class GamePage extends StatefulWidget {
  final GameStore store;
  final ValueNotifier<AppThemeId> themeId;
  final ValueNotifier<AppLanguage> lang;
  final GameMode mode;

  const GamePage({
    super.key,
    required this.store,
    required this.themeId,
    required this.lang,
    required this.mode,
  });

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  final SoundManager _sounds = SoundManager();
  final math.Random _rng = math.Random();
  final GlobalKey<ExitGuardState> _exitGuardKey = GlobalKey<ExitGuardState>();

  LanguageDictionary? _dict;
  String _answer = '';
  List<String> _guesses = [];
  String _current = '';
  bool _loading = true;
  bool _finished = false;
  bool _won = false;
  bool _hapticsOn = true;
  int _hintsUsed = 0;
  int _level = 1;
  int _score = 0;
  int _best = 0;
  int _secondsLeft = kSpeedLimitSeconds;
  int _xpGained = 0;
  int? _elapsedSeconds;
  DateTime _roundStartedAt = DateTime.now();
  Timer? _timer;
  PlayerProgress _progress = PlayerProgress.empty();
  List<String> _newAchievements = <String>[];
  String _playerName = '';

  AppLanguage get _lang => widget.lang.value;
  AppStrings get _s => AppStrings(_lang);
  RoundRules get _rules => rulesFor(widget.mode, _level);
  int get _lockedCount => (_rules.lockedPrefix + _hintsUsed).clamp(0, kWordLength).toInt();
  AppPalette get _palette => paletteFor(widget.themeId.value);
  String _dailyKey() => '${_lang.code}_${dateKey(DateTime.now().toUtc())}';

  @override
  void initState() {
    super.initState();
    widget.lang.addListener(_onLangChanged);
    InterstitialAdManager.instance.preload();
    _boot();
  }

  @override
  void dispose() {
    widget.lang.removeListener(_onLangChanged);
    _timer?.cancel();
    _sounds.dispose();
    super.dispose();
  }

  void _onLangChanged() {
    if (!mounted) return;
    _boot();
  }

  Future<void> _boot() async {
    _timer?.cancel();
    _timer = null;
    if (mounted) {
      setState(() {
        _loading = true;
        _finished = false;
        _won = false;
        _guesses = [];
        _current = '';
        _hintsUsed = 0;
        _level = 1;
        _score = 0;
        _xpGained = 0;
        _elapsedSeconds = null;
        _newAchievements = <String>[];
        _answer = '';
        _secondsLeft = kSpeedLimitSeconds;
      });
    }
    final soundOn = await widget.store.loadSoundOn();
    final hapticsOn = await widget.store.loadHapticsOn();
    _hapticsOn = hapticsOn;
    _sounds.enabled = soundOn;
    final bundle = await DictionaryRepository.loadBundled();
    final progress = await widget.store.loadProgress();
    final best = await widget.store.loadBest(widget.mode, _lang);
    final name = await widget.store.loadPlayerName();
    if (!mounted) return;
    _dict = bundle.forLanguage(_lang);
    _progress = progress;
    _best = best;
    _playerName = name;
    await _startRound(resetScore: true);
    if (widget.mode == GameMode.speed) {
      _startTimer();
    }
    unawaited(_refreshRemote());
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        unawaited(checkForUpdatesUi(context, widget.store, _palette, _s, manual: false));
      }
    });
  }

  Future<void> _refreshRemote() async {
    final remote = await DictionaryRepository.fetchRemote();
    if (remote == null || !mounted) return;
    _dict = remote.forLanguage(_lang);
  }

  Future<void> _startRound({required bool resetScore}) async {
    final dict = _dict;
    if (dict == null) return;
    if (resetScore) {
      _score = 0;
      _level = 1;
    }
    final lang = _lang;
    final rules = rulesFor(widget.mode, _level);
    String answer = '';
    if (widget.mode == GameMode.daily) {
      answer = dict.dailyWord(DateTime.now().toUtc()) ?? '';
    } else {
      final recent = await widget.store.loadRecentWords(lang);
      final exclude = recent.toSet();
      if (_answer.isNotEmpty) exclude.add(normalizeWord(lang, _answer));
      answer = dict.randomWord(
        minTier: rules.minTier,
        maxTier: rules.maxTier,
        rng: _rng,
        exclude: exclude,
      );
      if (answer.isNotEmpty) {
        await widget.store.pushRecentWord(lang, normalizeWord(lang, answer));
      }
    }
    List<String> guesses = <String>[];
    int hints = 0;
    if (widget.mode == GameMode.daily) {
      final key = _dailyKey();
      guesses = await widget.store.loadGuesses(key);
      hints = await widget.store.loadHints(key);
    }
    var won = false;
    var finished = false;
    if (widget.mode == GameMode.daily) {
      final normAnswer = normalizeWord(lang, answer);
      won = guesses.isNotEmpty && normalizeWord(lang, guesses.last) == normAnswer;
      finished = won || guesses.length >= rules.attempts;
    }
    if (!mounted) return;
    setState(() {
      _answer = answer;
      _guesses = guesses;
      _current = '';
      _hintsUsed = hints.clamp(0, rules.maxHints).toInt();
      _won = won;
      _finished = finished;
      _loading = false;
      _roundStartedAt = DateTime.now();
      _xpGained = 0;
      _elapsedSeconds = null;
    });
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = kSpeedLimitSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_loading || _finished) return;
      final next = _secondsLeft - 1;
      setState(() => _secondsLeft = next < 0 ? 0 : next);
      if (next <= 0) {
        t.cancel();
        _finishSpeed();
      }
    });
  }

  Future<void> _finishSpeed() async {
    if (_finished || !mounted) return;
    _sounds.lose();
    _vibrate(heavy: true);
    setState(() {
      _finished = true;
      _won = false;
      _current = '';
    });
    await _onRunEnded();
  }

  Future<void> _onRunEnded() async {
    final single = isSingleWord(widget.mode);
    final attempts = single ? (_guesses.isEmpty ? 1 : _guesses.length) : 0;
    final sessionWon = _won || (!single && _score > 0);
    final record = await widget.store.recordRound(
      mode: widget.mode,
      lang: _lang,
      won: sessionWon,
      score: _score,
      attempts: attempts,
    );
    if (widget.mode == GameMode.daily) {
      await widget.store.recordFinished(
        _dailyKey(),
        won: _won,
        attempts: attempts,
      );
    }
    final elapsed = widget.mode == GameMode.speed
        ? (kSpeedLimitSeconds - _secondsLeft)
        : DateTime.now().difference(_roundStartedAt).inSeconds;
    if (!mounted) return;
    setState(() {
      _progress = record.progress;
      _best = record.best;
      _newAchievements = record.update.newAchievements;
      _xpGained = record.update.xpGained;
      _elapsedSeconds = elapsed < 0 ? 0 : elapsed;
    });
    if (submitsToLeaderboard(widget.mode)) {
      final boardScore = leaderboardScoreFor(
        widget.mode,
        won: _won,
        score: _score,
        attempts: attempts,
      );
      if (boardScore > 0) {
        final name = _playerName.trim().isEmpty ? (_s.isAr ? 'لاعب' : 'Player') : _playerName.trim();
        final deviceId = await widget.store.loadDeviceId();
        unawaited(LeaderboardService.submitScore(
          name: name,
          mode: widget.mode.name,
          lang: _lang.code,
          score: boardScore,
          deviceId: deviceId,
        ));
      }
    }
    InterstitialAdManager.instance.onRoundFinished();
  }

  void _toast(String message) {
    toastMessage(context, message);
  }

  void _vibrate({bool light = false, bool medium = false, bool heavy = false}) {
    if (!_hapticsOn) return;
    if (heavy) {
      HapticFeedback.heavyImpact();
    } else if (medium) {
      HapticFeedback.mediumImpact();
    } else if (light) {
      HapticFeedback.selectionClick();
    }
  }

  void _onKey(String letter) {
    if (_finished || _loading) return;
    final maxTyped = kWordLength - _lockedCount;
    if (_current.length >= maxTyped) return;
    _sounds.tap();
    _vibrate(light: true);
    final ch = _lang == AppLanguage.en ? letter.toUpperCase() : letter;
    setState(() => _current = _current + ch);
  }

  void _onBackspace() {
    if (_finished || _loading || _current.isEmpty) return;
    _sounds.tap();
    _vibrate(light: true);
    setState(() => _current = _current.substring(0, _current.length - 1));
  }

  void _useHint() {
    if (_finished || _loading || _answer.isEmpty) return;
    final s = _s;
    final rules = _rules;
    if (_hintsUsed >= rules.maxHints) {
      _toast(s.hintLimit);
      return;
    }
    if (_lockedCount >= kWordLength) {
      _toast(s.allLocked);
      return;
    }
    final nextHints = _hintsUsed + 1;
    final nextLocked = (rules.lockedPrefix + nextHints).clamp(0, kWordLength).toInt();
    var typed = normalizeWord(_lang, _current);
    final diff = nextLocked - _lockedCount;
    if (diff > 0 && typed.isNotEmpty) {
      final remove = diff > typed.length ? typed.length : diff;
      typed = typed.substring(remove);
    }
    final maxTyped = kWordLength - nextLocked;
    if (typed.length > maxTyped) typed = typed.substring(0, maxTyped);
    _sounds.tap();
    _vibrate(light: true);
    setState(() {
      _hintsUsed = nextHints;
      _current = typed;
    });
    if (widget.mode == GameMode.daily) {
      widget.store.saveHints(_dailyKey(), nextHints);
    }
    _toast(s.hintLocked(nextLocked));
  }

  Future<void> _onEnter() async {
    if (_finished || _loading || _answer.isEmpty) return;
    final s = _s;
    final lang = _lang;
    final needed = kWordLength - _lockedCount;
    final typedNorm = normalizeWord(lang, _current);
    if (typedNorm.length < needed) {
      _toast(s.typeMore);
      return;
    }
    final guess = composeWordGuess(
      lang: lang,
      answer: _answer,
      typed: _current,
      lockedCount: _lockedCount,
    );
    if (normalizeWord(lang, guess).length < kWordLength) {
      _toast(s.needFive);
      return;
    }
    final result = evaluateWord(lang, _answer, guess);
    final won = result.every((st) => st == LetterStatus.correct);
    final rules = _rules;
    final guesses = <String>[..._guesses, guess];
    final attemptsOut = !won && guesses.length >= rules.attempts;

    if (won) {
      _sounds.win();
      _vibrate(medium: true);
    } else if (attemptsOut) {
      _sounds.lose();
      _vibrate(heavy: true);
    } else if (result.any((st) => st != LetterStatus.absent)) {
      _sounds.correct();
    } else {
      _sounds.wrong();
    }

    setState(() {
      _guesses = guesses;
      _current = '';
    });

    if (widget.mode == GameMode.daily) {
      await widget.store.saveGuesses(_dailyKey(), guesses);
      await widget.store.saveHints(_dailyKey(), _hintsUsed);
    }

    if (won) {
      if (isMultiWord(widget.mode)) {
        _score = _score + 1;
        _toast(s.correctNext);
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (!mounted || _finished) return;
        await _startNextWord();
        return;
      }
      setState(() {
        _won = true;
        _finished = true;
      });
      await _onRunEnded();
      return;
    }

    if (widget.mode == GameMode.zen) {
      return;
    }

    if (attemptsOut) {
      if (widget.mode == GameMode.speed) {
        _toast('${s.skippedWord}: $_answer');
        await Future<void>.delayed(const Duration(milliseconds: 650));
        if (!mounted || _finished) return;
        await _startNextWord();
        return;
      }
      setState(() {
        _won = false;
        _finished = true;
      });
      await _onRunEnded();
    }
  }

  Future<void> _startNextWord() async {
    if (!mounted) return;
    setState(() {
      _level = _level + 1;
      _guesses = [];
      _current = '';
      _hintsUsed = 0;
      _won = false;
      _finished = false;
      _xpGained = 0;
      _elapsedSeconds = null;
    });
    await _startRound(resetScore: false);
  }

  Future<void> _revealZen() async {
    if (_finished || _loading) return;
    setState(() {
      _won = false;
      _finished = true;
    });
    await _onRunEnded();
  }

  Future<void> _newSession() async {
    _timer?.cancel();
    _timer = null;
    if (!mounted) return;
    setState(() {
      _score = 0;
      _level = 1;
      _guesses = [];
      _current = '';
      _hintsUsed = 0;
      _won = false;
      _finished = false;
      _xpGained = 0;
      _elapsedSeconds = null;
      _newAchievements = <String>[];
      _answer = '';
    });
    await _startRound(resetScore: true);
    if (widget.mode == GameMode.speed) {
      _startTimer();
    }
  }

  Future<void> _handleNext() async {
    await InterstitialAdManager.instance.showIfAllowed();
    if (!mounted) return;
    if (widget.mode == GameMode.daily) {
      Navigator.of(context).maybePop();
    } else {
      await _newSession();
    }
  }

  Map<String, LetterStatus> _keyStatus() {
    final map = <String, LetterStatus>{};
    for (final guess in _guesses) {
      final statuses = evaluateWord(_lang, _answer, guess);
      final letters = normalizeWord(_lang, guess).split('');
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
    final s = _s;
    final lang = _lang;
    String text;
    if (isSingleWord(widget.mode)) {
      if (_guesses.isEmpty) {
        _toast(s.typeMore);
        return;
      }
      final puzzleNo = puzzleNumberFor(DateTime.now().toUtc());
      final title = widget.mode == GameMode.daily
          ? '$kAppName — ${modeName(widget.mode, s)} #$puzzleNo'
          : '$kAppName — ${modeName(widget.mode, s)}';
      text = buildShareText(
        puzzleNumber: puzzleNo,
        guesses: _guesses,
        answer: _answer,
        won: _won,
        maxAttempts: _rules.attempts,
        title: title,
        lang: lang,
      );
    } else {
      final label = widget.mode == GameMode.endless
          ? s.bestWords
          : (widget.mode == GameMode.speed ? s.bestSpeed : s.bestZen);
      text = buildSummaryShareText(
        modeLabel: modeName(widget.mode, s),
        score: _score,
        scoreLabel: label,
        extra: _progress.streak > 0 ? s.streakLine(_progress.streak) : null,
      );
    }
    try {
      await Share.share(text);
    } catch (_) {
      if (mounted) _toast(s.shareResult);
    }
  }

  Future<void> _openStats() async {
    final stats = await widget.store.loadStats();
    if (!mounted) return;
    await showStatsDialog(context, _palette, stats, _s);
  }

  void _openSettings() {
    showSettingsSheet(
      context: context,
      store: widget.store,
      themeId: widget.themeId,
      lang: widget.lang,
      onStats: _openStats,
      onAchievements: () => showAchievementsDialog(
        context,
        palette: _palette,
        s: _s,
        progress: _progress,
        playerName: _playerName,
      ),
      onLeaderboard: () => showLeaderboardSheet(
        context: context,
        store: widget.store,
        palette: _palette,
        lang: _lang,
        s: _s,
        initialMode: widget.mode,
      ),
      onHelp: () => showHelpDialog(context, _palette, _s),
      onAbout: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AboutPage(themeId: widget.themeId)),
      ),
    );
  }

  void _handleBack() {
    final guard = _exitGuardKey.currentState;
    if (guard != null) {
      unawaited(guard.requestExit());
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Widget _buildHeader(AppPalette palette, AppStrings s) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: s.back,
            onPressed: _handleBack,
            icon: Icon(Icons.arrow_back_rounded, color: palette.icon),
          ),
          Expanded(
            child: Text(
              modeName(widget.mode, s),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: palette.title,
              ),
            ),
          ),
          IconButton(
            tooltip: s.settings,
            onPressed: _openSettings,
            icon: Icon(Icons.settings_rounded, color: palette.icon),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusLine(AppPalette palette, AppStrings s) {
    final rules = _rules;
    String line;
    if (widget.mode == GameMode.speed) {
      line = '${s.secondsLine(_secondsLeft)} · ${s.wordsLine(_score)}';
    } else if (widget.mode == GameMode.endless) {
      line = '${s.levelLine(_level)} · ${s.wordsLine(_score)}';
    } else if (widget.mode == GameMode.zen) {
      line = s.wordsLine(_score);
    } else {
      final attemptNo = (_guesses.length + 1).clamp(1, rules.attempts).toInt();
      line = s.attemptBanner(modeName(widget.mode, s), attemptNo, rules.attempts);
    }
    final used = _guesses.length;
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      child: Column(
        children: [
          Text(
            line,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: palette.subtitle),
          ),
          if (isSingleWord(widget.mode)) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(rules.attempts, (i) {
                final filled = i < used;
                final color = filled
                    ? (_finished && _won && i == used - 1 ? palette.correct : palette.present)
                    : palette.barEmpty;
                return Container(
                  width: 18,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBoard(AppPalette palette) {
    final rules = _rules;
    final maxRows = rules.attempts > 6 ? 6 : rules.attempts;
    final totalRows = _guesses.length + (_finished ? 0 : 1);
    final start = totalRows > maxRows ? totalRows - maxRows : 0;

    final rowLetters = <String>[];
    final rowStatus = <List<LetterStatus>?>[];
    final rowLocked = <int>[];
    for (var r = 0; r < maxRows; r++) {
      final idx = start + r;
      if (idx < _guesses.length) {
        final g = _guesses[idx];
        rowLetters.add(g);
        rowStatus.add(evaluateWord(_lang, _answer, g));
        rowLocked.add(0);
      } else if (idx == _guesses.length && !_finished) {
        final locked = _lockedCount;
        final prefix = lockedPrefixFor(_lang, _answer, locked);
        final typedNorm = normalizeWord(_lang, _current);
        rowLetters.add(prefix + typedNorm);
        rowStatus.add(null);
        rowLocked.add(locked);
      } else {
        rowLetters.add('');
        rowStatus.add(null);
        rowLocked.add(0);
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final byWidth = (constraints.maxWidth - gap * 6) / kWordLength;
        final byHeight = (constraints.maxHeight - gap * maxRows) / maxRows;
        final size = math.min(byWidth, byHeight).clamp(30.0, 58.0).toDouble();
        final rows = <Widget>[];
        for (var r = 0; r < maxRows; r++) {
          final letters = rowLetters[r];
          final statuses = rowStatus[r];
          final locked = rowLocked[r];
          rows.add(
            Padding(
              padding: EdgeInsets.symmetric(vertical: gap / 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(kWordLength, (i) {
                  final letter = i < letters.length ? letters[i] : '';
                  final status = (statuses != null && i < statuses.length)
                      ? statuses[i]
                      : LetterStatus.unknown;
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: gap / 2),
                    child: LetterTile(
                      key: ValueKey<String>('tile_${r}_$i'),
                      letter: letter,
                      status: status,
                      locked: locked > 0 && i < locked,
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

  Widget _buildKeyboard(AppPalette palette, AppStrings s) {
    final keyStatus = _keyStatus();
    final rows = keyboardRowsFor(_lang);
    final showHint = _rules.maxHints > 0;
    final remainingHints = (_rules.maxHints - _hintsUsed).clamp(0, 99).toInt();
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
              child: Row(
                children: [
                  for (final letter in row)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2.5),
                        child: KeyButton(
                          palette: palette,
                          label: letter,
                          status: keyStatus[normalizeWord(_lang, letter)] ?? LetterStatus.unknown,
                          onTap: () => _onKey(letter),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: KeyButton(
                      palette: palette,
                      icon: Icons.backspace_outlined,
                      backgroundColor: palette.keyMutedBg,
                      foregroundColor: palette.keyMutedText,
                      onTap: _onBackspace,
                    ),
                  ),
                ),
                if (showHint)
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: KeyButton(
                        palette: palette,
                        label: s.hintWithCount(remainingHints),
                        wide: true,
                        backgroundColor:
                            remainingHints > 0 ? AppColors.amber : palette.keyMutedBg,
                        foregroundColor:
                            remainingHints > 0 ? Colors.white : palette.keyMutedText,
                        onTap: _useHint,
                      ),
                    ),
                  ),
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: KeyButton(
                      palette: palette,
                      label: s.enterButton,
                      wide: true,
                      backgroundColor: palette.correct,
                      foregroundColor: palette.correctText,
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

  Widget _buildResult(AppPalette palette, AppStrings s) {
    final single = isSingleWord(widget.mode);
    final statuses = single
        ? _guesses.map((g) => evaluateWord(_lang, _answer, g)).toList()
        : const <List<LetterStatus>>[];
    String bestLabel = '';
    if (widget.mode == GameMode.endless) {
      bestLabel = s.bestWords;
    } else if (widget.mode == GameMode.speed) {
      bestLabel = s.bestSpeed;
    } else if (widget.mode == GameMode.zen) {
      bestLabel = s.bestZen;
    }
    return ResultScreen(
      won: _won,
      isSingleWord: single,
      modeTitle: modeName(widget.mode, s),
      answer: _answer,
      translation: translationFor(_lang, _answer),
      guesses: List<String>.from(_guesses),
      guessStatuses: statuses,
      attemptsUsed: _guesses.length,
      maxAttempts: _rules.attempts,
      elapsedSeconds: _elapsedSeconds,
      xpGained: _xpGained,
      score: _score,
      best: _best,
      bestLabel: bestLabel,
      newAchievements: _newAchievements.map((id) => achievementTitle(id, _lang)).toList(),
      palette: palette,
      s: s,
      onNext: _handleNext,
      onShare: _shareResult,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeId>(
      valueListenable: widget.themeId,
      builder: (context, id, _) {
        final palette = paletteFor(id);
        return ValueListenableBuilder<AppLanguage>(
          valueListenable: widget.lang,
          builder: (context, lang, _) {
            final s = AppStrings(lang);
            return ExitGuard(
              key: _exitGuardKey,
              enabled: !_loading && !_finished,
              strings: s,
              child: Container(
                decoration: BoxDecoration(gradient: palette.gradient),
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  body: SafeArea(
                    child: _loading
                        ? Center(child: CircularProgressIndicator(color: palette.accent))
                        : Column(
                            children: [
                              Expanded(
                                child: _finished
                                    ? _buildResult(palette, s)
                                    : Column(
                                        children: [
                                          _buildHeader(palette, s),
                                          _buildStatusLine(palette, s),
                                          Expanded(child: Center(child: _buildBoard(palette))),
                                          if (widget.mode == GameMode.zen)
                                            Padding(
                                              padding: const EdgeInsets.only(bottom: 2),
                                              child: TextButton.icon(
                                                onPressed: _revealZen,
                                                style: TextButton.styleFrom(
                                                  foregroundColor: palette.title,
                                                ),
                                                icon: const Icon(Icons.visibility_rounded),
                                                label: Text(s.revealAnswer),
                                              ),
                                            ),
                                          _buildKeyboard(palette, s),
                                        ],
                                      ),
                              ),
                              const GameBannerAd(),
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
