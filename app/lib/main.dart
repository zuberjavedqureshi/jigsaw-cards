import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'dart:async';

import 'feedback/sounds.dart';
import 'progression/progress.dart';
import 'state/settings.dart';
import 'ui/journey_screens.dart';
import 'ui/sunlit_theme.dart';

Future<void> main() async => runApp(await startApp());

/// Prepares everything the app needs before its first frame and returns the
/// app. Shared by [main] and the performance build's entry point
/// (`main_perf.dart`, W5-P6), which only adds its overlay around it.
Future<Widget> startApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicences();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Saved progress is loaded before the first frame, so every screen can
  // read it synchronously.
  final prefs = await SharedPreferences.getInstance();
  // Preload the sound effects in the background (silent if unavailable),
  // once the first frame is on screen (W5-P6): creating eight sound players
  // does not compete with starting up. Playing loads them on demand too.
  unawaited(
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then(
      (_) => SoundEngine.instance.warmUp(),
    ),
  );
  return ProviderScope(
    overrides: [
      progressStoreProvider.overrideWithValue(PreferencesProgressStore(prefs)),
      settingsStoreProvider.overrideWithValue(PreferencesSettingsStore(prefs)),
    ],
    child: const JigsawCardsApp(),
  );
}

/// Lists the bundled display font's SIL OFL licence (W5-P3) with the other
/// open-source licences.
void registerFontLicences() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL-Fredoka.txt');
    yield LicenseEntryWithLineBreaks(const ['Fredoka (display font)'], text);
  });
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
