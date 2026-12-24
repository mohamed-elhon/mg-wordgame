import 'dart:async';

import 'package:flutter/material.dart';

import 'about_page.dart';
import 'dictionary.dart';
import 'game_logic.dart';
import 'game_page.dart';
import 'l10n.dart';
import 'modes.dart';
import 'panels.dart';
import 'progress.dart';
import 'social.dart';
import 'stats_store.dart';
import 'theme.dart';

class StartPage extends StatefulWidget {
  final GameStore store;
  final ValueNotifier<AppThemeId> themeId;
  final ValueNotifier<AppLanguage> lang;

  const StartPage({
    super.key,
    required this.store,
    required this.themeId,
    required this.lang,
  });

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> with WidgetsBindingObserver {
  PlayerProgress _progress = PlayerProgress.empty();
  Map<GameMode, int> _bests = <GameMode, int>{};
  bool _dailyFinished = false;
  String _playerName = '';
  GameStats _stats = GameStats.empty();
  AppLanguage? _loadedLang;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.lang.addListener(_onLangChanged);
    _load();
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      DictionaryRepository.fetchRemote().then((value) {
        if (value != null && mounted) _load();
      });
    });
  }

  @override
  void dispose() {
    widget.lang.removeListener(_onLangChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  void _onLangChanged() {
    if (_loadedLang != widget.lang.value) _load();
  }

  Future<void> _load() async {
    final lang = widget.lang.value;
    final bundle = await DictionaryRepository.loadBundled();
    final dict = bundle.forLanguage(lang);
    final progress = await widget.store.loadProgress();
    final bests = <GameMode, int>{};
    for (final m in kHomeModes) {
      if (hasHighScore(m)) {
        bests[m] = await widget.store.loadBest(m, lang);
      }
    }
    final name = await widget.store.loadPlayerName();
    final stats = await widget.store.loadStats();
    final utcNow = DateTime.now().toUtc();
    final dayKey = dateKey(utcNow);
    final dailyWord = dict.dailyWord(utcNow) ?? '';
    final guesses = await widget.store.loadGuesses('${lang.code}_$dayKey');
    var dailyFinished = false;
    if (guesses.isNotEmpty) {
      final normAnswer = normalizeWord(lang, dailyWord);
      if (normalizeWord(lang, guesses.last) == normAnswer) dailyFinished = true;
      if (guesses.length >= 6) dailyFinished = true;
    }
    if (!mounted) return;
    setState(() {
      _progress = progress;
      _bests = bests;
      _playerName = name;
      _stats = stats;
      _dailyFinished = dailyFinished;
      _loadedLang = lang;
    });
  }

  Future<void> _openGame(GameMode mode) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GamePage(
          store: widget.store,
          themeId: widget.themeId,
          lang: widget.lang,
          mode: mode,
        ),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _toggleLanguage() async {
    final next = widget.lang.value == AppLanguage.ar ? AppLanguage.en : AppLanguage.ar;
    widget.lang.value = next;
    await widget.store.saveLanguage(next);
  }

  void _openSettings(AppPalette palette, AppStrings s) {
    showSettingsSheet(
      context: context,
      store: widget.store,
      themeId: widget.themeId,
      lang: widget.lang,
      onStats: () => showStatsDialog(context, palette, _stats, s),
      onAchievements: () => showAchievementsDialog(
        context,
        palette: palette,
        s: s,
        progress: _progress,
        playerName: _playerName,
      ),
      onLeaderboard: () => showLeaderboardSheet(
        context: context,
        store: widget.store,
        palette: palette,
        lang: widget.lang.value,
        s: s,
      ),
      onHelp: () => showHelpDialog(context, palette, s),
      onAbout: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AboutPage(themeId: widget.themeId)),
      ),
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
            return Container(
              decoration: BoxDecoration(gradient: palette.gradient),
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      _buildHeader(palette, s, lang),
                      const SizedBox(height: 10),
                      _buildPlayerCard(palette, s, lang),
                      const SizedBox(height: 16),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.92,
                        children: [
                          for (final mode in kHomeModes)
                            _ModeCard(
                              mode: mode,
                              palette: palette,
                              s: s,
                              best: _bests[mode] ?? 0,
                              dailyFinished: _dailyFinished,
                              onTap: () => _openGame(mode),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.emoji_events_rounded,
                              label: s.achievements,
                              palette: palette,
                              onTap: () => showAchievementsDialog(
                                context,
                                palette: palette,
                                s: s,
                                progress: _progress,
                                playerName: _playerName,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.leaderboard_rounded,
                              label: s.leaderboard,
                              palette: palette,
                              onTap: () => showLeaderboardSheet(
                                context: context,
                                store: widget.store,
                                palette: palette,
                                lang: lang,
                                s: s,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.person_pin_rounded,
                              label: s.aboutDesigner,
                              palette: palette,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AboutPage(themeId: widget.themeId),
                                ),
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildHeader(AppPalette palette, AppStrings s, AppLanguage lang) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kAppName,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: palette.title,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                s.tagline,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.subtitle),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: _toggleLanguage,
          style: TextButton.styleFrom(
            backgroundColor: palette.panel,
            foregroundColor: palette.title,
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(lang == AppLanguage.ar ? 'EN' : 'ع', style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
        IconButton(
          tooltip: s.stats,
          onPressed: () => showStatsDialog(context, palette, _stats, s),
          icon: Icon(Icons.bar_chart_rounded, color: palette.icon),
        ),
        IconButton(
          tooltip: s.settings,
          onPressed: () => _openSettings(palette, s),
          icon: Icon(Icons.settings_rounded, color: palette.icon),
        ),
      ],
    );
  }

  Widget _buildPlayerCard(AppPalette palette, AppStrings s, AppLanguage lang) {
    final level = _progress.level;
    final into = xpIntoLevel(_progress.xp);
    final need = xpForNextLevel(level);
    final frac = need <= 0 ? 0.0 : (into / need).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.correct,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'LV $level',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: palette.correctText,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleForLevel(level, lang),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: palette.dark ? Colors.white : palette.title,
                      ),
                    ),
                    if (_progress.streak > 0)
                      Text(
                        s.streakLine(_progress.streak),
                        style: TextStyle(fontSize: 12, color: palette.subtitle),
                      ),
                  ],
                ),
              ),
              Text(
                '${_progress.xp} XP',
                style: TextStyle(fontWeight: FontWeight.w900, color: palette.present, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 8,
              backgroundColor: palette.barEmpty,
              color: palette.correct,
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              s.xpLine(into, need),
              style: TextStyle(fontSize: 11, color: palette.subtitle),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final GameMode mode;
  final AppPalette palette;
  final AppStrings s;
  final int best;
  final bool dailyFinished;
  final VoidCallback onTap;

  const _ModeCard({
    required this.mode,
    required this.palette,
    required this.s,
    required this.best,
    required this.dailyFinished,
    required this.onTap,
  });

  IconData get _icon {
    switch (mode) {
      case GameMode.daily:
        return Icons.today_rounded;
      case GameMode.classic:
        return Icons.grid_view_rounded;
      case GameMode.endless:
        return Icons.all_inclusive_rounded;
      case GameMode.speed:
        return Icons.bolt_rounded;
      case GameMode.expert:
        return Icons.psychology_rounded;
      case GameMode.zen:
        return Icons.self_improvement_rounded;
    }
  }

  String get _bestLabel {
    switch (mode) {
      case GameMode.classic:
      case GameMode.expert:
        return s.bestAttempts;
      case GameMode.endless:
        return s.bestWords;
      case GameMode.speed:
        return s.bestSpeed;
      case GameMode.zen:
        return s.bestZen;
      case GameMode.daily:
        return '';
    }
  }

  String get _bestLine {
    if (mode == GameMode.daily) {
      return dailyFinished ? '✓ ${s.dailyDone.split('—').first.trim()}' : s.dailyNew;
    }
    if (best <= 0) return s.noBest;
    return '$_bestLabel: $best';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: palette.panel,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_icon, size: 20, color: palette.correct),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      modeName(mode, s),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: palette.dark ? Colors.white : palette.title,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Text(
                  modeDescription(mode, s),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, height: 1.3, color: palette.subtitle),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _bestLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: mode == GameMode.daily && dailyFinished ? palette.correct : palette.present,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final AppPalette palette;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            children: [
              Icon(icon, color: palette.correct, size: 22),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: palette.dark ? Colors.white : palette.title,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
