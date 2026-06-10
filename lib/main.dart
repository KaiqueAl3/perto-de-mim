import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'providers/alerts_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/explore_provider.dart';
import 'providers/history_provider.dart';
import 'providers/location_provider.dart';
import 'providers/map_provider.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // App continua mesmo sem .env; erros de chave são tratados nos serviços
  }

  final storage = await StorageService.create();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocationProvider()),
        ChangeNotifierProvider(create: (_) => MapProvider()),
        ChangeNotifierProvider(create: (_) => ExploreProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => AlertsProvider()),
        ChangeNotifierProvider(create: (_) => HistoryProvider(storage)),
      ],
      child: PertoDeMimApp(storage: storage),
    ),
  );
}

class PertoDeMimApp extends StatefulWidget {
  final StorageService storage;
  const PertoDeMimApp({super.key, required this.storage});

  @override
  State<PertoDeMimApp> createState() => _PertoDeMimAppState();
}

class _PertoDeMimAppState extends State<PertoDeMimApp> {
  late bool _onboardingDone = widget.storage.onboardingDone;

  void _finishOnboarding() {
    widget.storage.setOnboardingDone();
    setState(() => _onboardingDone = true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PertoDeMim',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: _onboardingDone
          ? const MainShell()
          : OnboardingScreen(onDone: _finishOnboarding),
    );
  }
}
