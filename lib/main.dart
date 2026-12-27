import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/auth_service.dart';
import 'utils/app_theme.dart';
import 'widgets/biometric_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inisialisasi format tanggal bahasa Indonesia
  await initializeDateFormatting('id_ID', null);

  // Cek onboarding & session login
  final prefs = await SharedPreferences.getInstance();
  final bool hasSeenOnboarding = prefs.getBool(OnboardingScreen.prefKey) ?? false;
  final bool isLoggedIn = await AuthService.isLoggedIn();

  // Set status bar transparan dengan ikon gelap (karena background terang iOS)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(
    ProviderScope(
      child: MaoneArtKeuanganApp(
        showOnboarding: !hasSeenOnboarding,
        isLoggedIn: isLoggedIn,
      ),
    ),
  );
}

class MaoneArtKeuanganApp extends StatelessWidget {
  final bool showOnboarding;
  final bool isLoggedIn;

  const MaoneArtKeuanganApp({
    super.key,
    required this.showOnboarding,
    required this.isLoggedIn,
  });

  Widget _getHome() {
    if (showOnboarding) {
      return const OnboardingScreen();
    }
    if (!isLoggedIn) {
      return const LoginScreen();
    }
    return const BiometricGate(child: MainNavigationScreen());
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: MaterialApp(
        title: 'MaoneArt Keuangan',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: _getHome(),
      ),
    );
  }
}
