import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'game_logic.dart';
import 'theme.dart';
import 'update_service.dart';

class AboutPage extends StatelessWidget {
  final ValueNotifier<AppThemeId> themeId;
  const AboutPage({super.key, required this.themeId});

  Future<void> _open(BuildContext context, String url) async {
    try {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('مش قدرت أفتح الرابط: $url')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('مش قدرت أفتح الرابط: $url')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeId>(
      valueListenable: themeId,
      builder: (context, id, _) {
        final palette = paletteFor(id);
        return Container(
          decoration: BoxDecoration(gradient: palette.gradient),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: const Text('عن المصمم', style: TextStyle(fontWeight: FontWeight.w900)),
              foregroundColor: palette.icon,
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: palette.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Image.asset(
                            'assets/images/icon.png',
                            width: 84,
                            height: 84,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'محمد جمعة',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: palette.title,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'مصمم ومبرمج مواقع وتطبيقات الأندرويد',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: palette.subtitle,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sinai Digital',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: palette.correct,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _LinkCard(
                    palette: palette,
                    icon: Icons.language_rounded,
                    title: 'الموقع',
                    value: 'mohameed-gomaa.web.app',
                    onTap: () => _open(context, 'https://mohameed-gomaa.web.app/'),
                  ),
                  _LinkCard(
                    palette: palette,
                    icon: Icons.chat_rounded,
                    title: 'واتساب / هاتف',
                    value: '01096123416',
                    onTap: () => _open(context, 'https://wa.me/201096123416'),
                  ),
                  _LinkCard(
                    palette: palette,
                    icon: Icons.call_rounded,
                    title: 'اتصال مباشر',
                    value: '01096123416',
                    onTap: () => _open(context, 'tel:01096123416'),
                  ),
                  _LinkCard(
                    palette: palette,
                    icon: Icons.mail_rounded,
                    title: 'البريد',
                    value: 'mohamed.elhon@gmail.com',
                    onTap: () => _open(context, 'mailto:mohamed.elhon@gmail.com'),
                  ),
                  _LinkCard(
                    palette: palette,
                    icon: Icons.send_rounded,
                    title: 'القناة على تيليجرام',
                    value: 't.me/Sinaidigitalweb',
                    onTap: () => _open(context, 'https://t.me/Sinaidigitalweb'),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      '$kAppName · v$kAppVersion',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.subtitle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LinkCard extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  const _LinkCard({
    required this.palette,
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: palette.panel,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: palette.correct, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.subtitle,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        value,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: palette.dark ? Colors.white : palette.title,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.open_in_new_rounded,
                  size: 18,
                  color: palette.subtitle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
