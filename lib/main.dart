import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'providers/safety_provider.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var useDemoMode = false;
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase not configured for this platform yet — launch in UI Preview (Demo Mode)
    useDemoMode = true;
  }
  runApp(WomenSafetySosApp(isDemoMode: useDemoMode));
}

class WomenSafetySosApp extends StatelessWidget {
  final bool isDemoMode;

  const WomenSafetySosApp({super.key, this.isDemoMode = false});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SafetyProvider(isDemoMode: isDemoMode),
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
