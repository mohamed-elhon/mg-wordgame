import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'game_logic.dart';
import 'leaderboard_service.dart';
import 'l10n.dart';
import 'modes.dart';
import 'panels.dart' show showNameDialog;
import 'progress.dart';
import 'stats_store.dart';
import 'theme.dart';

Future<void> showAchievementsDialog(
  BuildContext context, {
  required AppPalette palette,
  required AppStrings s,
  required PlayerProgress progress,
  required String playerName,
}) {
  final level = progress.level;
  final name = playerName.trim().isEmpty ? (s.isAr ? 'لاعب' : 'Player') : playerName.trim();
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.achievements, textAlign: TextAlign.center),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${s.levelLine(level)} · ${titleForLevel(level, s.lang)} · ${progress.xp} XP',
                style: TextStyle(fontWeight: FontWeight.w800, color: palette.subtitle),
              ),
              const SizedBox(height: 10),
              for (final a in kAchievements)
                Builder(builder: (context) {
                  final unlocked = progress.achievements.contains(a.id);
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 2),
                    leading: Icon(
                      unlocked ? Icons.emoji_events_rounded : Icons.lock_outline_rounded,
                      color: unlocked ? palette.present : palette.subtitle,
                    ),
                    title: Text(
                      achievementTitle(a.id, s.lang),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: palette.dark ? Colors.white : palette.title,
                      ),
                    ),
                    subtitle: Text(
                      achievementDesc(a.id, s.lang),
                      style: TextStyle(fontSize: 12, color: palette.subtitle),
                    ),
                    trailing: unlocked
                        ? IconButton(
                            icon: Icon(Icons.share_rounded, color: palette.correct),
                            onPressed: () {
                              showAchievementCardDialog(
                                context,
                                palette: palette,
                                s: s,
                                achievementId: a.id,
                                playerName: name,
                                level: level,
                              );
                            },
                          )
                        : null,
                  );
                }),
              if (progress.achievements.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(s.noAchievementYet, style: TextStyle(color: palette.subtitle)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(s.done, style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
      ],
    ),
  );
}

Future<void> showAchievementCardDialog(
  BuildContext context, {
  required AppPalette palette,
  required AppStrings s,
  required String achievementId,
  required String playerName,
  required int level,
}) async {
  final key = GlobalKey();
  await showDialog<void>(
    context: context,
    builder: (ctx) {
      var busy = false;
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> shareCard() async {
            if (busy) return;
            setDialogState(() => busy = true);
            try {
              final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
              if (boundary != null) {
                final image = await boundary.toImage(pixelRatio: 2.5);
                final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
                if (byteData != null) {
                  final bytes = byteData.buffer.asUint8List();
                  final dir = await getTemporaryDirectory();
                  final file = File('${dir.path}/kalimat_$achievementId.png');
                  await file.writeAsBytes(bytes, flush: true);
                  await Share.shareXFiles(
                    [XFile(file.path)],
                    text: '${achievementTitle(achievementId, s.lang)} — $kAppName',
                  );
                }
              }
            } catch (_) {
              // المشاركة مش متاحة
            }
            if (ctx.mounted) setDialogState(() => busy = false);
          }

          return AlertDialog(
            content: SingleChildScrollView(
              child: RepaintBoundary(
                key: key,
                child: _AchievementCard(
                  palette: palette,
                  s: s,
                  achievementId: achievementId,
                  playerName: playerName,
                  level: level,
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.done)),
              ElevatedButton.icon(
                onPressed: busy ? null : shareCard,
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.accentText,
                ),
                icon: const Icon(Icons.share_rounded),
                label: Text(s.shareCard),
              ),
            ],
          );
        },
      );
    },
  );
}

class _AchievementCard extends StatelessWidget {
  final AppPalette palette;
  final AppStrings s;
  final String achievementId;
  final String playerName;
  final int level;

  const _AchievementCard({
    required this.palette,
    required this.s,
    required this.achievementId,
    required this.playerName,
    required this.level,
  });

  @override
  Widget build(BuildContext context) {
    final name = playerName.trim().isEmpty ? (s.isAr ? 'لاعب' : 'Player') : playerName.trim();
    return Container(
      width: 300,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: palette.gradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            kAppName,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: palette.title),
          ),
          const SizedBox(height: 14),
          Icon(Icons.emoji_events_rounded, size: 58, color: palette.present),
          const SizedBox(height: 10),
          Text(
            achievementTitle(achievementId, s.lang),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: palette.title),
          ),
          const SizedBox(height: 4),
          Text(
            achievementDesc(achievementId, s.lang),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: palette.subtitle),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: palette.panel,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  name,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: palette.dark ? Colors.white : palette.title),
                ),
                const SizedBox(height: 2),
                Text(
                  '${s.levelLine(level)} · ${titleForLevel(level, s.lang)}',
                  style: TextStyle(fontSize: 12, color: palette.subtitle),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showLeaderboardSheet({
  required BuildContext context,
  required GameStore store,
  required AppPalette palette,
  required AppLanguage lang,
  required AppStrings s,
  GameMode initialMode = GameMode.classic,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _LeaderboardSheet(
      store: store,
      palette: palette,
      lang: lang,
      s: s,
      initialMode: initialMode,
    ),
  );
}

class _LeaderboardSheet extends StatefulWidget {
  final GameStore store;
  final AppPalette palette;
  final AppLanguage lang;
  final AppStrings s;
  final GameMode initialMode;

  const _LeaderboardSheet({
    required this.store,
    required this.palette,
    required this.lang,
    required this.s,
    required this.initialMode,
  });

  @override
  State<_LeaderboardSheet> createState() => _LeaderboardSheetState();
}

class _LeaderboardSheetState extends State<_LeaderboardSheet> {
  static const List<GameMode> _modes = [
    GameMode.classic,
    GameMode.endless,
    GameMode.speed,
    GameMode.expert,
  ];

  late GameMode _mode;
  List<LeaderboardEntry>? _entries;
  bool _loading = true;
  String _name = '';

  @override
  void initState() {
    super.initState();
    _mode = _modes.contains(widget.initialMode) ? widget.initialMode : GameMode.classic;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _entries = null;
    });
    final name = await widget.store.loadPlayerName();
    final entries = await LeaderboardService.fetch(
      mode: _mode.name,
      lang: widget.lang.code,
    );
    if (!mounted) return;
    setState(() {
      _name = name;
      _entries = entries;
      _loading = false;
    });
  }

  Future<void> _editName() async {
    final result = await showNameDialog(context, _name, widget.palette, widget.s);
    if (result == null) return;
    await widget.store.savePlayerName(result);
    if (mounted) setState(() => _name = result);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final s = widget.s;
    final season = seasonKeyFor(DateTime.now());
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: palette.sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(color: palette.barEmpty, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.leaderboardTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: palette.dark ? Colors.white : palette.title,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: s.leaderboardRefresh,
                    onPressed: _load,
                    icon: Icon(Icons.refresh_rounded, color: palette.correct),
                  ),
                  IconButton(
                    tooltip: s.playerName,
                    onPressed: _editName,
                    icon: Icon(Icons.person_rounded, color: palette.correct),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(s.seasonLabel(season), style: TextStyle(fontSize: 12, color: palette.subtitle)),
                  const Spacer(),
                  Text(
                    _name.isEmpty ? s.playerNameHint : _name,
                    style: TextStyle(fontSize: 12, color: palette.subtitle),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                children: [
                  for (final m in _modes)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(modeName(m, s)),
                        selected: _mode == m,
                        selectedColor: palette.accent,
                        backgroundColor: palette.panel,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _mode == m ? palette.accentText : (palette.dark ? Colors.white : palette.title),
                        ),
                        onSelected: (_) {
                          setState(() => _mode = m);
                          _load();
                        },
                      ),
                    ),
                ],
              ),
            ),
            Expanded(child: _buildBody(palette, s)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(AppPalette palette, AppStrings s) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: palette.accent));
    }
    final entries = _entries;
    if (entries == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            s.leaderboardOffline,
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.subtitle, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }
    if (entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            s.leaderboardEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.subtitle, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final e = entries[index];
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: palette.panel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: palette.correct),
                ),
              ),
              Expanded(
                child: Text(
                  e.name,
                  style: TextStyle(fontWeight: FontWeight.w800, color: palette.dark ? Colors.white : palette.title),
                ),
              ),
              Text(
                '${e.score}',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: palette.present),
              ),
            ],
          ),
        );
      },
    );
  }
}
