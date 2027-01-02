import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'core/api_client.dart';
import 'core/app_language.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.init();
  await AppLanguage.load();
  runApp(const S2KTourApp());
}

class S2KTourApp extends StatelessWidget {
  const S2KTourApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppTheme.appName,
      debugShowCheckedModeBanner: false,
      navigatorKey: ApiClient.navigatorKey,
      theme: AppTheme.build(),
      home: const SplashScreen(),
      routes: {
        '/login': (_) => const LoginScreen(),
      },
    );
  }
}
