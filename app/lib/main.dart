import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'progression/progress.dart';
import 'ui/journey_screens.dart';
import 'ui/sunlit_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Saved progress is loaded before the first frame, so every screen can
  // read it synchronously.
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        progressStoreProvider.overrideWithValue(
          PreferencesProgressStore(prefs),
        ),
      ],
      child: const JigsawCardsApp(),
    ),
  );
}

class JigsawCardsApp extends StatelessWidget {
  const JigsawCardsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jigsaw Cards',
      debugShowCheckedModeBanner: false,
      theme: Sunlit.theme(),
      home: const HomeScreen(),
    );
  }
}
