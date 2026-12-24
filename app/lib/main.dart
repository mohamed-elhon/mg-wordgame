import 'dart:async';

import 'package:flutter/material.dart';

import 'src/ads.dart';
import 'src/game_logic.dart';
import 'src/start_page.dart';
import 'src/stats_store.dart';
import 'src/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(initAds());
  final store = GameStore();
  final initialId = themeIdFromName(await store.loadThemeId());
  runApp(WordGameApp(store: store, initialThemeId: initialId));
}

class WordGameApp extends StatefulWidget {
  final GameStore store;
  final AppThemeId initialThemeId;
  const WordGameApp({super.key, required this.store, required this.initialThemeId});

  @override
  State<WordGameApp> createState() => _WordGameAppState();
}

class _WordGameAppState extends State<WordGameApp> {
  late final ValueNotifier<AppThemeId> _themeId;

  @override
  void initState() {
    super.initState();
    _themeId = ValueNotifier<AppThemeId>(widget.initialThemeId);
  }

  @override
  void dispose() {
    _themeId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeId>(
      valueListenable: _themeId,
      builder: (context, id, _) {
        final palette = paletteFor(id);
        return MaterialApp(
          title: kAppName,
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(palette),
          themeMode: ThemeMode.light,
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: StartPage(store: widget.store, themeId: _themeId),
        );
      },
    );
  }
}
