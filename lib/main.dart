import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'core/api_client.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.init();
  runApp(const S2KTourApp());
}

class S2KTourApp extends StatefulWidget {
  const S2KTourApp({super.key});

  @override
  State<S2KTourApp> createState() => _S2KTourAppState();
}

class _S2KTourAppState extends State<S2KTourApp> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final res = await ApiClient.get("settings.php");
      if (res['status'] == 'success' && res['data'] != null) {
        AppTheme.applySettings(res['data']);
      }
    } catch (_) {}
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(backgroundColor: Color(0xFF000000)),
      );
    }
    return MaterialApp(
      title: AppTheme.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: const SplashScreen(),
    );
  }
}