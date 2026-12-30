import 'package:flutter/material.dart';
import 'config/app_theme.dart';
import 'config/firebase_config.dart';
import 'screens/auth/accessibility_setup_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/auth/google_confirm_screen.dart';
import 'screens/auth/profile_setup_screen.dart';
import 'screens/dashboard/main_dashboard.dart';
import 'services/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LuckyHandCricketApp());
}

class LuckyHandCricketApp extends StatefulWidget {
  const LuckyHandCricketApp({super.key});

  @override
  State<LuckyHandCricketApp> createState() => _LuckyHandCricketAppState();
}

class _LuckyHandCricketAppState extends State<LuckyHandCricketApp> {
  final AppState _appState = AppState();

  @override
  void initState() {
    super.initState();
    _appState.initialize();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _appState,
      builder: (context, _) {
        final theme = AppTheme.buildTheme(
          highContrast: _appState.isVisuallyImpaired,
        );
        return MaterialApp(
          title: FirebaseConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: theme,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: TextScaler.linear(_appState.textScaleFactor),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: switch (_appState.stage) {
            AppStage.loading => const _SplashScreen(),
            AppStage.auth => AuthScreen(appState: _appState),
            AppStage.googleConfirm => GoogleConfirmScreen(appState: _appState),
            AppStage.profileSetup => ProfileSetupScreen(appState: _appState),
            AppStage.accessibilitySetup =>
              AccessibilitySetupScreen(appState: _appState),
            AppStage.dashboard => MainDashboard(appState: _appState),
          },
        );
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label: 'Lucky Hand Cricket logo',
              image: true,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(
                  'assets/images/app_logo.png',
                  width: 120,
                  height: 120,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'LUCKY HAND CRICKET',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: AppColors.trophyGold,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(color: AppColors.trophyGold),
          ],
        ),
      ),
    );
  }
}
