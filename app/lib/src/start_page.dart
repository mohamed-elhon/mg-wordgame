import 'package:flutter/material.dart';

import 'about_page.dart';
import 'game_logic.dart';
import 'game_page.dart';
import 'stats_store.dart';
import 'theme.dart';

class StartPage extends StatelessWidget {
  final GameStore store;
  final ValueNotifier<AppThemeId> themeId;
  const StartPage({super.key, required this.store, required this.themeId});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeId>(
      valueListenable: themeId,
      builder: (context, id, _) {
        final palette = paletteFor(id);
        const letters = ['ا', 'ل', 'ي', 'و', 'م'];
        return Container(
          decoration: BoxDecoration(gradient: palette.gradient),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < letters.length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: _LogoLetter(
                                letter: letters[i],
                                color: i == 1 || i == 3 ? palette.present : palette.correct,
                                textColor: i == 1 || i == 3 ? palette.presentText : palette.correctText,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      Text(
                        kAppName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: palette.title,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'كلمة عربية جديدة كل يوم · 6 محاولات · 5 حروف',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: palette.subtitle,
                        ),
                      ),
                      const SizedBox(height: 38),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => GamePage(store: store, themeId: themeId),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.accentText,
                            minimumSize: const Size(0, 54),
                            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: const Text('ابدأ اللعب'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AboutPage(themeId: themeId),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(foregroundColor: palette.title),
                        child: const Text(
                          'عن المصمم',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LogoLetter extends StatelessWidget {
  final String letter;
  final Color color;
  final Color textColor;
  const _LogoLetter({required this.letter, required this.color, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w900,
          color: textColor,
          height: 1.1,
        ),
      ),
    );
  }
}
