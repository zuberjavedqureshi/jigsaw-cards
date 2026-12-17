import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'experiments/connected/connected_screen.dart';
import 'ui/puzzle_screen.dart';
import 'ui/sunlit_theme.dart';

/// EXPERIMENT BRANCH ONLY (M3.2): the app opens the connected-groups
/// prototype. `--dart-define=CONNECTED_GROUPS=false` opens the approved
/// picture-swap game instead.
const connectedGroupsExperiment = bool.fromEnvironment(
  'CONNECTED_GROUPS',
  defaultValue: true,
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ProviderScope(child: JigsawCardsApp()));
}

class JigsawCardsApp extends StatelessWidget {
  const JigsawCardsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jigsaw Cards',
      debugShowCheckedModeBanner: false,
      theme: Sunlit.theme(),
      home: const Scaffold(
        body: connectedGroupsExperiment ? ConnectedScreen() : PuzzleScreen(),
      ),
    );
  }
}
