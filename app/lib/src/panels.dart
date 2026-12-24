import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'about_page.dart';
import 'game_logic.dart';
import 'l10n.dart';
import 'stats_store.dart';
import 'theme.dart';
import 'update_service.dart';

Future<void> showSettingsSheet({
  required BuildContext context,
  required GameStore store,
  required ValueNotifier<AppThemeId> themeId,
  required ValueNotifier<AppLanguage> lang,
  required VoidCallback onStats,
  required VoidCallback onAchievements,
  required VoidCallback onLeaderboard,
  required VoidCallback onHelp,
  required VoidCallback onAbout,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => SettingsSheet(
      store: store,
      themeId: themeId,
      lang: lang,
      onStats: onStats,
      onAchievements: onAchievements,
      onLeaderboard: onLeaderboard,
      onHelp: onHelp,
      onAbout: onAbout,
    ),
  );
}

class SettingsSheet extends StatefulWidget {
  final GameStore store;
  final ValueNotifier<AppThemeId> themeId;
  final ValueNotifier<AppLanguage> lang;
  final VoidCallback onStats;
  final VoidCallback onAchievements;
  final VoidCallback onLeaderboard;
  final VoidCallback onHelp;
  final VoidCallback onAbout;

  const SettingsSheet({
    super.key,
    required this.store,
    required this.themeId,
    required this.lang,
    required this.onStats,
    required this.onAchievements,
    required this.onLeaderboard,
    required this.onHelp,
    required this.onAbout,
  });

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  bool _soundOn = true;
  bool _hapticsOn = true;
  String _name = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sound = await widget.store.loadSoundOn();
    final haptics = await widget.store.loadHapticsOn();
    final name = await widget.store.loadPlayerName();
    if (!mounted) return;
    setState(() {
      _soundOn = sound;
      _hapticsOn = haptics;
      _name = name;
    });
  }

  Future<void> _toggleSound(bool value) async {
    setState(() => _soundOn = value);
    await widget.store.saveSoundOn(value);
  }

  Future<void> _toggleHaptics(bool value) async {
    setState(() => _hapticsOn = value);
    await widget.store.saveHapticsOn(value);
  }

  Future<void> _selectLanguage(AppLanguage value) async {
    if (widget.lang.value == value) return;
    widget.lang.value = value;
    await widget.store.saveLanguage(value);
  }

  Future<void> _editName(AppPalette palette, AppStrings s) async {
    final result = await showNameDialog(context, _name, palette, s);
    if (result == null) return;
    await widget.store.savePlayerName(result);
    if (mounted) setState(() => _name = result);
  }

  void _selectTheme(AppThemeId id) {
    widget.themeId.value = id;
    widget.store.saveThemeId(id.name);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeId>(
      valueListenable: widget.themeId,
      builder: (context, id, _) {
        return ValueListenableBuilder<AppLanguage>(
          valueListenable: widget.lang,
          builder: (context, lang, _) {
            final palette = paletteFor(id);
            final s = AppStrings(lang);
            final darkText = palette.dark ? Colors.white : palette.title;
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
                      _SectionTitle(text: s.language, palette: palette),
                      Row(
                        children: [
                          Expanded(
                            child: _ChoiceButton(
                              label: s.arabicLabel,
                              selected: lang == AppLanguage.ar,
                              palette: palette,
                              onTap: () => _selectLanguage(AppLanguage.ar),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ChoiceButton(
                              label: s.englishLabel,
                              selected: lang == AppLanguage.en,
                              palette: palette,
                              onTap: () => _selectLanguage(AppLanguage.en),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        leading: Icon(Icons.person_rounded, color: palette.correct),
                        title: Text(s.playerName, style: TextStyle(fontWeight: FontWeight.w900, color: darkText)),
                        subtitle: Text(
                          _name.isEmpty ? s.playerNameHint : _name,
                          style: TextStyle(fontSize: 12, color: palette.subtitle),
                        ),
                        trailing: Icon(Icons.edit_rounded, color: palette.subtitle),
                        onTap: () => _editName(palette, s),
                      ),
                      Divider(color: palette.barEmpty),
                      _SectionTitle(text: s.theme, palette: palette),
                      const SizedBox(height: 8),
                      for (final option in kPalettes)
                        _ThemeOption(
                          palette: option,
                          selected: option.id == widget.themeId.value,
                          sheetPalette: palette,
                          onTap: () => setState(() => _selectTheme(option.id)),
                        ),
                      const SizedBox(height: 6),
                      Divider(color: palette.barEmpty),
                      SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        secondary: Icon(
                          _soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                          color: palette.correct,
                        ),
                        title: Text(s.sound, style: TextStyle(fontWeight: FontWeight.w900, color: darkText)),
                        subtitle: Text(
                          _soundOn ? s.soundOnSub : s.soundOffSub,
                          style: TextStyle(fontSize: 12, color: palette.subtitle),
                        ),
                        value: _soundOn,
                        activeColor: palette.accent,
                        onChanged: _toggleSound,
                      ),
                      SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        secondary: Icon(
                          _hapticsOn ? Icons.vibration_rounded : Icons.phone_android_rounded,
                          color: palette.correct,
                        ),
                        title: Text(s.haptics, style: TextStyle(fontWeight: FontWeight.w900, color: darkText)),
                        subtitle: Text(
                          _hapticsOn ? s.hapticsOnSub : s.hapticsOffSub,
                          style: TextStyle(fontSize: 12, color: palette.subtitle),
                        ),
                        value: _hapticsOn,
                        activeColor: palette.accent,
                        onChanged: _toggleHaptics,
                      ),
                      Divider(color: palette.barEmpty),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.bar_chart_rounded,
                        label: s.stats,
                        onTap: () {
                          Navigator.pop(context);
                          widget.onStats();
                        },
                      ),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.emoji_events_rounded,
                        label: s.achievements,
                        onTap: () {
                          Navigator.pop(context);
                          widget.onAchievements();
                        },
                      ),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.leaderboard_rounded,
                        label: s.leaderboard,
                        onTap: () {
                          Navigator.pop(context);
                          widget.onLeaderboard();
                        },
                      ),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.menu_book_rounded,
                        label: s.help,
                        onTap: () {
                          Navigator.pop(context);
                          widget.onHelp();
                        },
                      ),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.system_update_rounded,
                        label: s.checkUpdates,
                        onTap: () => checkForUpdatesUi(context, widget.store, palette, s, manual: true),
                      ),
                      _SettingsTile(
                        palette: palette,
                        icon: Icons.person_pin_rounded,
                        label: s.aboutDesigner,
                        onTap: () {
                          Navigator.pop(context);
                          widget.onAbout();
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
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final AppPalette palette;
  const _SectionTitle({required this.text, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w900,
          color: palette.dark ? Colors.white : palette.title,
        ),
      ),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  final String label;
  final bool selected;
  final AppPalette palette;
  final VoidCallback onTap;
  const _ChoiceButton({required this.label, required this.selected, required this.palette, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? palette.accent : palette.panel,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? palette.accent : palette.cardBorder),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: selected ? palette.accentText : (palette.dark ? Colors.white : palette.title),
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

Future<String?> showNameDialog(BuildContext context, String current, AppPalette palette, AppStrings s) async {
  final controller = TextEditingController(text: current);
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.playerName, textAlign: TextAlign.center),
      content: TextField(
        controller: controller,
        maxLength: 16,
        autofocus: true,
        decoration: InputDecoration(hintText: s.playerNameHint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          style: ElevatedButton.styleFrom(
            backgroundColor: palette.accent,
            foregroundColor: palette.accentText,
          ),
          child: Text(s.save),
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}

Future<void> checkForUpdatesUi(
  BuildContext context,
  GameStore store,
  AppPalette palette,
  AppStrings s, {
  required bool manual,
}) async {
  if (manual) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.updateChecking), duration: const Duration(milliseconds: 1200)),
    );
  }
  final update = await UpdateService.checkForUpdate();
  if (!context.mounted) return;
  if (update == null) {
    if (manual) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.updateLatest('v$kAppVersion'))));
    }
    return;
  }
  if (!manual) {
    final skipped = await store.loadSkippedUpdate();
    if (!context.mounted) return;
    if (skipped == '${update.tag}|${dateKey(DateTime.now())}') return;
  }
  if (!context.mounted) return;
  await _showUpdateDialog(context, store, palette, s, update);
}

Future<void> _showUpdateDialog(
  BuildContext context,
  GameStore store,
  AppPalette palette,
  AppStrings s,
  AppUpdate update,
) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      var busy = false;
      String? status;
      Future<void> openPage() async {
        try {
          final ok = await launchUrl(Uri.parse(update.releaseUrl), mode: LaunchMode.externalApplication);
          if (!ok && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.updateLinkFailed)));
          }
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.updateLinkFailed)));
          }
        }
      }

      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> downloadAndInstall() async {
            if (update.apkUrl == null) {
              Navigator.pop(ctx);
              await openPage();
              return;
            }
            setDialogState(() {
              busy = true;
              status = s.updateDownloading(0);
            });
            try {
              final path = await UpdateService.downloadApk(
                update,
                onProgress: (p) {
                  if (!ctx.mounted) return;
                  setDialogState(() => status = s.updateDownloading((p * 100).round()));
                },
              );
              if (!ctx.mounted) return;
              setDialogState(() => status = s.updateInstalling);
              final error = await UpdateService.installApk(path);
              if (!ctx.mounted) return;
              if (error.isNotEmpty) {
                setDialogState(() {
                  busy = false;
                  status = s.updatePermission;
                });
              } else {
                Navigator.pop(ctx);
              }
            } catch (_) {
              if (!ctx.mounted) return;
              setDialogState(() {
                busy = false;
                status = s.updateFailed;
              });
            }
          }

          return AlertDialog(
            title: Text(s.updateTitle, textAlign: TextAlign.center),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s.updateBody(update.version, kAppVersion)),
                  if (update.notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(update.notes, textAlign: TextAlign.center),
                  ],
                  if (status != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      status!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.correct, fontWeight: FontWeight.w800),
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
                        store.saveSkippedUpdate('${update.tag}|${dateKey(DateTime.now())}');
                        Navigator.pop(ctx);
                      },
                child: Text(s.updateLater),
              ),
              ElevatedButton(
                onPressed: busy ? null : downloadAndInstall,
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.accentText,
                ),
                child: Text(update.apkUrl == null ? s.updateOpenPage : s.updateDownload),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<void> showStatsDialog(BuildContext context, AppPalette palette, GameStats stats, AppStrings s) {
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
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.statsTitle, textAlign: TextAlign.center),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _StatBox(palette: palette, value: '$total', label: s.statPlayed),
                _StatBox(palette: palette, value: '$winPct%', label: s.statWinPct),
                _StatBox(palette: palette, value: '${stats.currentStreak}', label: s.statStreak),
                _StatBox(palette: palette, value: '${stats.maxStreak}', label: s.statMaxStreak),
              ],
            ),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                s.distribution,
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
                            alignment: AlignmentDirectional.centerStart,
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
          child: Text(s.done, style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
      ],
    ),
  );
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
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: palette.correct),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: palette.subtitle),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showHelpDialog(BuildContext context, AppPalette palette, AppStrings s) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.help, textAlign: TextAlign.center),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in s.helpLines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(line),
              ),
          ],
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

void openAboutPage(BuildContext context, ValueNotifier<AppThemeId> themeId) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => AboutPage(themeId: themeId),
    ),
  );
}

void toastMessage(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message, textAlign: TextAlign.center),
      duration: const Duration(milliseconds: 1500),
    ),
  );
}
