import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/l10n.dart';
import 'screens/home_screen.dart';
import 'services/account_service.dart';
import 'services/haptic_service.dart';
import 'services/sound_service.dart';
import 'services/widget_bridge.dart';
import 'services/storage_service.dart';
import 'theme/chrono_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The instrument is designed for a single portrait composition.
  await SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final storage = await StorageService.init();
  ChronoColors.apply(ChronoThemeX.fromName(storage.lastTheme));
  L.apply(AppLanguage.fromCode(storage.language));
  HapticService.enabled = storage.hapticsEnabled;
  SoundService.enabled = storage.soundsEnabled;
  SoundService.init(); // loads in the background; no need to wait
  WidgetBridge.setPrefs(numerals: storage.widgetNumerals, calendar: storage.calendar);

  // Optional sign-in + backup. Stays offline until Firebase is configured.
  final account = AccountService(storage);
  AccountService.instance = account;
  account.init();

  runApp(ChronoDialApp(storage: storage));
}

class ChronoDialApp extends StatelessWidget {
  const ChronoDialApp({super.key, required this.storage});

  final StorageService storage;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ChronoColors.notifier, L.notifier]),
      builder: (context, child) {
        final theme = buildChronoTheme();
        return MaterialApp(
          title: 'ChronoDial',
          debugShowCheckedModeBanner: false,
          theme: theme,
          darkTheme: theme,
          themeMode: ChronoColors.palette.isLight ? ThemeMode.light : ThemeMode.dark,
          home: child,
          // Right-to-left for Arabic, Kurdish Sorani, Persian and Urdu.
          builder: (context, app) => Directionality(
            textDirection: L.direction,
            child: app ?? const SizedBox.shrink(),
          ),
        );
      },
      child: HomeScreen(storage: storage),
    );
  }
}
