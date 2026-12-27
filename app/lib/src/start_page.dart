import 'dart:async';

import 'package:flutter/material.dart';

import 'about_page.dart';
import 'dictionary.dart';
import 'design_tokens.dart';
import 'game_logic.dart';
import 'game_page.dart';
import 'home_widgets.dart';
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
  int _tab = 0;
  int _version = 0;
  Duration _timeLeft = _untilUtcMidnight();
  Timer? _countdown;

  static Duration _untilUtcMidnight() {
    final now = DateTime.now().toUtc();
    final next = DateTime.utc(now.year, now.month, now.day + 1);
    final diff = next.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.lang.addListener(_onLangChanged);
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _timeLeft = _untilUtcMidnight());
    });
    _load();
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      DictionaryRepository.fetchRemote().then((value) {
        if (value != null && mounted) _load();
      });
    });
  }

  @override
  void dispose() {
    _countdown?.cancel();
    widget.lang.removeListener(_onLangChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() => _timeLeft = _untilUtcMidnight());
      _load();
    }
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
      _version++;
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

  Future<void> _editName(AppPalette palette, AppStrings s) async {
    final result = await showNameDialog(context, _playerName, palette, s);
    if (result == null) return;
    await widget.store.savePlayerName(result);
    if (mounted) _load();
  }

  Future<void> _openSettings(AppPalette palette, AppStrings s) async {
    await showSettingsSheet(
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
      onAbout: () => _openAbout(),
    );
    if (mounted) _load();
  }

  void _openAbout() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AboutPage(themeId: widget.themeId)),
    );
  }

  String _bestText(GameMode mode, AppStrings s) {
    if (!hasHighScore(mode)) return '';
    final best = _bests[mode] ?? 0;
    if (best <= 0) return '';
    switch (mode) {
      case GameMode.classic:
      case GameMode.expert:
        return '${s.bestAttempts}: $best';
      case GameMode.endless:
        return '${s.bestWords}: $best';
      case GameMode.speed:
        return '${s.bestSpeed}: $best';
      case GameMode.zen:
        return '${s.bestZen}: $best';
      case GameMode.daily:
        return '';
    }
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
            final pages = <Widget>[
              _HomeTab(
                palette: palette,
                s: s,
                progress: _progress,
                dailyFinished: _dailyFinished,
                timeLeft: _timeLeft,
                bestTextFor: (m) => _bestText(m, s),
                onOpenMode: _openGame,
                onToggleLanguage: _toggleLanguage,
                onStats: () => setState(() => _tab = 1),
                onSettings: () => _openSettings(palette, s),
              ),
              _StatsTab(
                palette: palette,
                s: s,
                progress: _progress,
                stats: _stats,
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
                  lang: lang,
                  s: s,
                ),
              ),
              _CalendarTab(
                key: ValueKey<String>('calendar_${lang.code}_$_version'),
                store: widget.store,
                lang: lang,
                palette: palette,
                s: s,
                onOpenDaily: () => _openGame(GameMode.daily),
              ),
              _ProfileTab(
                palette: palette,
                s: s,
                progress: _progress,
                stats: _stats,
                playerName: _playerName,
                onEditName: () => _editName(palette, s),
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
                  lang: lang,
                  s: s,
                ),
                onSettings: () => _openSettings(palette, s),
                onHelp: () => showHelpDialog(context, palette, s),
                onAbout: _openAbout,
              ),
            ];
            return Container(
              decoration: BoxDecoration(gradient: palette.gradient),
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: SafeArea(
                  child: IndexedStack(
                    index: _tab,
                    children: pages,
                  ),
                ),
                bottomNavigationBar: AppBottomNav(
                  selectedIndex: _tab,
                  onSelect: (i) => setState(() => _tab = i),
                  palette: palette,
                  s: s,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _HomeTab extends StatelessWidget {
  final AppPalette palette;
  final AppStrings s;
  final PlayerProgress progress;
  final bool dailyFinished;
  final Duration timeLeft;
  final String Function(GameMode) bestTextFor;
  final void Function(GameMode) onOpenMode;
  final VoidCallback onToggleLanguage;
  final VoidCallback onStats;
  final VoidCallback onSettings;

  const _HomeTab({
    required this.palette,
    required this.s,
    required this.progress,
    required this.dailyFinished,
    required this.timeLeft,
    required this.bestTextFor,
    required this.onOpenMode,
    required this.onToggleLanguage,
    required this.onStats,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    const modes = <GameMode>[
      GameMode.classic,
      GameMode.endless,
      GameMode.speed,
      GameMode.expert,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            Expanded(child: AppLogo(palette: palette)),
            Material(
              color: palette.card,
              borderRadius: BorderRadius.circular(AppRadii.md),
              child: InkWell(
                key: const ValueKey('language_toggle'),
                onTap: onToggleLanguage,
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: Text(
                    s.languageToggle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: palette.title,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: s.stats,
              onPressed: onStats,
              icon: Icon(Icons.bar_chart_rounded, color: palette.icon),
            ),
            IconButton(
              tooltip: s.settings,
              onPressed: onSettings,
              icon: Icon(Icons.settings_rounded, color: palette.icon),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ProfileSummaryCard(progress: progress, s: s, palette: palette),
        const SizedBox(height: 14),
        DailyChallengeCard(
          s: s,
          palette: palette,
          timeLeft: timeLeft,
          finished: dailyFinished,
          onPlay: () => onOpenMode(GameMode.daily),
        ),
        const SizedBox(height: 20),
        Text(
          s.gameModesTitle,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: palette.title,
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final half = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final mode in modes)
                  SizedBox(
                    width: half,
                    height: 126,
                    child: ModeCard(
                      mode: mode,
                      palette: palette,
                      s: s,
                      bestText: bestTextFor(mode),
                      onTap: () => onOpenMode(mode),
                    ),
                  ),
                SizedBox(
                  width: constraints.maxWidth,
                  height: 108,
                  child: ModeCard(
                    mode: GameMode.zen,
                    palette: palette,
                    s: s,
                    bestText: bestTextFor(GameMode.zen),
                    onTap: () => onOpenMode(GameMode.zen),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _StatsTab extends StatelessWidget {
  final AppPalette palette;
  final AppStrings s;
  final PlayerProgress progress;
  final GameStats stats;
  final VoidCallback onAchievements;
  final VoidCallback onLeaderboard;

  const _StatsTab({
    required this.palette,
    required this.s,
    required this.progress,
    required this.stats,
    required this.onAchievements,
    required this.onLeaderboard,
  });

  @override
  Widget build(BuildContext context) {
    final total = stats.played;
    final winPct = total == 0 ? 0 : ((stats.wins / total) * 100).round();
    final dist = List<int>.from(stats.distribution);
    while (dist.length < kMaxAttempts) {
      dist.add(0);
    }
    var maxDist = 0;
    for (final item in dist) {
      if (item > maxDist) maxDist = item;
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          s.statsTitle,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: palette.title,
          ),
        ),
        const SizedBox(height: 12),
        ProfileSummaryCard(progress: progress, s: s, palette: palette),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Row(
            children: [
              _StatTile(palette: palette, value: '$total', label: s.statPlayed),
              _StatTile(palette: palette, value: '$winPct%', label: s.statWinPct),
              _StatTile(palette: palette, value: '${stats.currentStreak}', label: s.statStreak),
              _StatTile(palette: palette, value: '${stats.maxStreak}', label: s.statMaxStreak),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.distribution,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: palette.title,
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
                              alignment: AlignmentDirectional.centerStart,
                              child: Container(
                                width: width,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: dist[i] == 0 ? palette.barEmpty : AppColors.mint,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${dist[i]}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: dist[i] == 0 ? palette.subtitle : Colors.white,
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
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onAchievements,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.amber,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                ),
                icon: const Icon(Icons.emoji_events_rounded),
                label: Text(s.achievements, style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onLeaderboard,
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.title,
                  side: BorderSide(color: palette.cardBorder, width: 1.5),
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                ),
                icon: const Icon(Icons.leaderboard_rounded),
                label: Text(s.leaderboard, style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final AppPalette palette;
  final String value;
  final String label;

  const _StatTile({required this.palette, required this.value, required this.label});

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
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: AppColors.mint,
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

enum _CalendarStatus { none, won, lost, upcoming }

class _DayInfo {
  final _CalendarStatus status;
  final String word;

  const _DayInfo({required this.status, required this.word});
}

class _CalendarTab extends StatefulWidget {
  final GameStore store;
  final AppLanguage lang;
  final AppPalette palette;
  final AppStrings s;
  final VoidCallback onOpenDaily;

  const _CalendarTab({
    super.key,
    required this.store,
    required this.lang,
    required this.palette,
    required this.s,
    required this.onOpenDaily,
  });

  @override
  State<_CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<_CalendarTab> {
  late DateTime _month;
  int? _selectedDay;
  bool _loading = true;
  Map<int, _DayInfo> _days = <int, _DayInfo>{};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().toUtc();
    _month = DateTime.utc(now.year, now.month, 1);
    _selectedDay = now.day;
    _loadMonth();
  }

  @override
  void didUpdateWidget(covariant _CalendarTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lang != widget.lang) {
      _loadMonth();
    }
  }

  Future<void> _loadMonth() async {
    setState(() {
      _loading = true;
    });
    final y = _month.year;
    final m = _month.month;
    final bundle = await DictionaryRepository.loadBundled();
    final dict = bundle.forLanguage(widget.lang);
    final today = DateTime.now().toUtc();
    final todayUtc = DateTime.utc(today.year, today.month, today.day);
    final maxAttempts = rulesFor(GameMode.daily, 1).attempts;
    final daysInMonth = DateTime.utc(y, m + 1, 0).day;
    final result = <int, _DayInfo>{};
    for (var d = 1; d <= daysInMonth; d++) {
      final day = DateTime.utc(y, m, d);
      final key = '${widget.lang.code}_${dateKey(day)}';
      final guesses = await widget.store.loadGuesses(key);
      final answer = dict.dailyWord(day) ?? '';
      if (day.isAfter(todayUtc)) {
        result[d] = _DayInfo(status: _CalendarStatus.upcoming, word: answer);
        continue;
      }
      if (guesses.isEmpty) {
        result[d] = _DayInfo(status: _CalendarStatus.none, word: answer);
        continue;
      }
      final won = normalizeWord(widget.lang, guesses.last) == normalizeWord(widget.lang, answer);
      final lost = !won && guesses.length >= maxAttempts;
      result[d] = _DayInfo(
        status: won ? _CalendarStatus.won : (lost ? _CalendarStatus.lost : _CalendarStatus.none),
        word: answer,
      );
    }
    if (!mounted) return;
    setState(() {
      _days = result;
      _loading = false;
    });
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime.utc(_month.year, _month.month + delta, 1);
      _selectedDay = null;
    });
    _loadMonth();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final s = widget.s;
    final y = _month.year;
    final m = _month.month;
    final daysInMonth = DateTime.utc(y, m + 1, 0).day;
    final firstWeekday = DateTime.utc(y, m, 1).weekday % 7;
    final now = DateTime.now().toUtc();
    final isCurrentMonth = now.year == y && now.month == m;
    final cells = <Widget>[];
    for (var i = 0; i < firstWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (var d = 1; d <= daysInMonth; d++) {
      final info = _days[d];
      final status = info?.status ?? _CalendarStatus.none;
      final isToday = isCurrentMonth && d == now.day;
      final selected = _selectedDay == d;
      Color bg = Colors.transparent;
      Color border = Colors.transparent;
      Color fg = palette.title;
      if (status == _CalendarStatus.won) {
        bg = AppColors.mint;
        fg = Colors.white;
      } else if (status == _CalendarStatus.lost) {
        bg = AppColors.pink.withOpacity(0.16);
        fg = AppColors.pink;
      } else if (status == _CalendarStatus.upcoming) {
        fg = palette.subtitle.withOpacity(0.55);
      }
      if (isToday) {
        border = AppColors.violet;
      }
      if (selected) {
        border = AppColors.amber;
      }
      cells.add(
        GestureDetector(
          onTap: () => setState(() => _selectedDay = d),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: border == Colors.transparent
                  ? null
                  : Border.all(color: border, width: 2),
            ),
            alignment: Alignment.center,
            child: Text(
              '$d',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        ),
      );
    }
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }
    final selectedInfo = _selectedDay != null ? _days[_selectedDay!] : null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          s.calendarTitle,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: palette.title,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: palette.cardBorder),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _changeMonth(-1),
                    icon: Icon(Icons.chevron_left_rounded, color: palette.icon),
                  ),
                  Expanded(
                    child: Text(
                      '${s.monthNames[m - 1]} $y',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: palette.title,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _changeMonth(1),
                    icon: Icon(Icons.chevron_right_rounded, color: palette.icon),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final w in s.weekdaysShort)
                    Expanded(
                      child: Text(
                        w,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: palette.subtitle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (_loading)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: CircularProgressIndicator(color: palette.accent),
                )
              else
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  children: cells,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_selectedDay != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              border: Border.all(color: palette.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$_selectedDay ${s.monthNames[m - 1]} $y',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: palette.title,
                        ),
                      ),
                    ),
                    if (isCurrentMonth && _selectedDay == now.day)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.violet.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(AppRadii.sm),
                        ),
                        child: Text(
                          s.calendarToday,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: AppColors.violet,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _statusLabel(selectedInfo?.status ?? _CalendarStatus.none, s),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.subtitle,
                  ),
                ),
                if (selectedInfo != null &&
                    (selectedInfo.status == _CalendarStatus.won ||
                        selectedInfo.status == _CalendarStatus.lost) &&
                    selectedInfo.word.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    selectedInfo.word,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: palette.title,
                    ),
                  ),
                ],
                if (isCurrentMonth && _selectedDay == now.day) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: widget.onOpenDaily,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.mint,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                      ),
                      child: Text(
                        (selectedInfo?.status == _CalendarStatus.won ||
                                selectedInfo?.status == _CalendarStatus.lost)
                            ? s.calendarViewResult
                            : s.playNow,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  String _statusLabel(_CalendarStatus status, AppStrings s) {
    switch (status) {
      case _CalendarStatus.won:
        return s.calendarWon;
      case _CalendarStatus.lost:
        return s.calendarLost;
      case _CalendarStatus.upcoming:
        return s.calendarUpcoming;
      case _CalendarStatus.none:
        return s.calendarEmpty;
    }
  }
}

class _ProfileTab extends StatelessWidget {
  final AppPalette palette;
  final AppStrings s;
  final PlayerProgress progress;
  final GameStats stats;
  final String playerName;
  final VoidCallback onEditName;
  final VoidCallback onAchievements;
  final VoidCallback onLeaderboard;
  final VoidCallback onSettings;
  final VoidCallback onHelp;
  final VoidCallback onAbout;

  const _ProfileTab({
    required this.palette,
    required this.s,
    required this.progress,
    required this.stats,
    required this.playerName,
    required this.onEditName,
    required this.onAchievements,
    required this.onLeaderboard,
    required this.onSettings,
    required this.onHelp,
    required this.onAbout,
  });

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    final displayName = playerName.trim().isEmpty ? s.noNameYet : playerName.trim();
    final into = xpIntoLevel(progress.xp);
    final need = xpForNextLevel(level);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          s.profileTitle,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: palette.title,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: AppDesignTokens.dailyGradient,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.35), width: 2),
                ),
                child: const Icon(Icons.person_rounded, color: Colors.white, size: 38),
              ),
              const SizedBox(height: 10),
              Text(
                displayName,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${s.levelTitleLine(level, titleForLevel(level, s.lang))} · ${progress.xp} XP',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withOpacity(0.88),
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: LinearProgressIndicator(
                  value: need <= 0 ? 0 : (into / need).clamp(0.0, 1.0).toDouble(),
                  minHeight: 8,
                  backgroundColor: Colors.white.withOpacity(0.25),
                  color: AppColors.mint,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                s.xpLine(into, need),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onEditName,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withOpacity(0.55)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                ),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: Text(s.editName, style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _ProfileStat(palette: palette, value: '${stats.played}', label: s.totalGamesLabel),
            _ProfileStat(palette: palette, value: '${progress.wordsSolved}', label: s.wordsSolvedLabel),
            _ProfileStat(palette: palette, value: '${progress.streak}', label: s.statStreak),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            children: [
              _ProfileTile(
                palette: palette,
                icon: Icons.emoji_events_rounded,
                label: s.achievements,
                onTap: onAchievements,
              ),
              _ProfileTile(
                palette: palette,
                icon: Icons.leaderboard_rounded,
                label: s.leaderboard,
                onTap: onLeaderboard,
              ),
              _ProfileTile(
                palette: palette,
                icon: Icons.settings_rounded,
                label: s.settings,
                onTap: onSettings,
              ),
              _ProfileTile(
                palette: palette,
                icon: Icons.menu_book_rounded,
                label: s.help,
                onTap: onHelp,
              ),
              _ProfileTile(
                palette: palette,
                icon: Icons.person_pin_rounded,
                label: s.aboutDesigner,
                onTap: onAbout,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final AppPalette palette;
  final String value;
  final String label;

  const _ProfileStat({
    required this.palette,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: palette.cardBorder),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: palette.title,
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

class _ProfileTile extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ProfileTile({
    required this.palette,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.violet.withOpacity(0.10),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Icon(icon, color: AppColors.violet, size: 20),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          color: palette.title,
        ),
      ),
      trailing: Icon(Icons.chevron_left_rounded, color: palette.subtitle),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
    );
  }
}
