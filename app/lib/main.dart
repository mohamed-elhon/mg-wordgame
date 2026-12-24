import 'dart:async';

import 'package:flutter/material.dart';

import 'src/ads.dart';
import 'src/l10n.dart';
import 'src/start_page.dart';
import 'src/stats_store.dart';
import 'src/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(initAds());
  final store = GameStore();
  final initialId = themeIdFromName(await store.loadThemeId());
  final initialLang = await store.loadLanguage();
  runApp(WordGameApp(store: store, initialThemeId: initialId, initialLang: initialLang));
}

class WordGameApp extends StatefulWidget {
  final GameStore store;
  final AppThemeId initialThemeId;
  final AppLanguage initialLang;

  const WordGameApp({
    super.key,
    required this.store,
    required this.initialThemeId,
    required this.initialLang,
  });

  @override
  State<WordGameApp> createState() => _WordGameAppState();
}

class _WordGameAppState extends State<WordGameApp> {
  late final ValueNotifier<AppThemeId> _themeId;
  late final ValueNotifier<AppLanguage> _lang;

  @override
  void initState() {
    super.initState();
    _themeId = ValueNotifier<AppThemeId>(widget.initialThemeId);
    _lang = ValueNotifier<AppLanguage>(widget.initialLang);
  }

  @override
  void dispose() {
    _themeId.dispose();
    _lang.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeId>(
      valueListenable: _themeId,
      builder: (context, id, _) {
        final palette = paletteFor(id);
        return ValueListenableBuilder<AppLanguage>(
          valueListenable: _lang,
          builder: (context, lang, _) {
            return MaterialApp(
              title: 'Kalimat | كلمات',
              debugShowCheckedModeBanner: false,
              theme: buildAppTheme(palette),
              themeMode: ThemeMode.light,
              builder: (context, child) => Directionality(
                textDirection: lang.direction,
                child: child ?? const SizedBox.shrink(),
              ),
              home: StartPage(store: widget.store, themeId: _themeId, lang: _lang),
            );
          },
        );
      },
    );
  }
}
