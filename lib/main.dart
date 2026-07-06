import 'package:engageai_sdk/engageai_sdk.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rive/rive.dart';

import 'screens/health_dashboard_screen.dart';
import 'services/engageai_setup.dart';
import 'services/health_service.dart';
import 'theme/health_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RiveNative.init();
  runApp(const CareFlowApp());
}

class CareFlowApp extends StatelessWidget {
  const CareFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: HealthTheme.primary,
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    );

    return MaterialApp(
      title: 'CareFlow',
      debugShowCheckedModeBanner: false,
      theme: baseTheme.copyWith(
        scaffoldBackgroundColor: HealthTheme.page,
        textTheme: GoogleFonts.interTextTheme(baseTheme.textTheme),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: HealthTheme.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            side: BorderSide(color: HealthTheme.border),
          ),
        ),
      ),
      home: const InitScreen(),
    );
  }
}

class InitScreen extends StatefulWidget {
  const InitScreen({super.key});

  @override
  State<InitScreen> createState() => _InitScreenState();
}

class _InitScreenState extends State<InitScreen> {
  static const serverUrl = 'https://engageai-sdk-production.up.railway.app';
  static const apiKey = 'eai_97dfb20948a0ea12a918538e98b6ad2d';

  late final HealthService _healthService;
  late final EngageAI _engageAI;
  late final EngageVoiceService _voiceService;
  late final EngageStreamingService _streamingService;

  String _status = 'Preparing your care workspace...';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    _healthService = HealthService();
    _engageAI = EngageAISetup.create(
      serverUrl: serverUrl,
      healthService: _healthService,
      apiKey: apiKey,
    );
    _voiceService = EngageVoiceService(config: _engageAI.config, voice: 'nova');
    _streamingService = EngageStreamingService(config: _engageAI.config);

    var engageReady = false;
    String? engageError;

    try {
      setState(() => _status = 'Registering CareFlow with EngageAI...');
      await _engageAI.initialize();
      engageReady = true;
    } catch (e) {
      engageError = e.toString();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HealthDashboardScreen(
          healthService: _healthService,
          engageAI: _engageAI,
          voiceService: _voiceService,
          streamingService: _streamingService,
          engageReady: engageReady,
          engageError: engageError,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF073B44), Color(0xFF0E9F9A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                ),
                child: const Icon(
                  Icons.health_and_safety_rounded,
                  color: Colors.white,
                  size: 44,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'CareFlow',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _status,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 28),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
