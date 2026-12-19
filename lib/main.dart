import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'services/storage_service.dart';
import 'theme/chrono_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The instrument is designed for a single portrait composition.
  await SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: ChronoColors.background,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  final storage = await StorageService.init();
  runApp(ChronoDialApp(storage: storage));
}

class ChronoDialApp extends StatelessWidget {
  const ChronoDialApp({super.key, required this.storage});

  final StorageService storage;

  @override
  Widget build(BuildContext context) {
    final theme = buildChronoTheme();
    return MaterialApp(
      title: 'ChronoDial',
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: theme,
      themeMode: ThemeMode.dark,
      home: HomeScreen(storage: storage),
    );
  }
}
