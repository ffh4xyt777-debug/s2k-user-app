import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/push_service.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;
  Timer? _textTimer;
  int _statusIndex = 0;
  bool _permissionAsked = false;

  final List<String> _statusList = [
    "Loading app data...",
    "Checking app security...",
    "Verifying server connection...",
    "Preparing tournament arena...",
  ];

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _textTimer = Timer.periodic(const Duration(milliseconds: 700), (timer) {
      if (_statusIndex < _statusList.length - 1) {
        setState(() => _statusIndex++);
      }
    });

    // প্রথমে পারমিশন চাওয়া (Splash দৃশ্যমান থাকবে)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _askNotificationPermission();
    });

    _initializeApp();
  }

  Future<void> _askNotificationPermission() async {
    if (_permissionAsked) return;
    _permissionAsked = true;
    try {
      // পারমিশন চাই — SplashScreen-এর ওপরই ডায়ালগ দেখাবে
      await PushService.init(askPermission: true);
    } catch (_) {}
  }

  Future<void> _initializeApp() async {
    try {
      final res = await ApiClient.get("settings.php");
      if (res['status'] == 'success' && res['data'] != null) {
        AppTheme.applySettings(res['data']);
      }
    } catch (_) {}

    // Preload splash data: auth check + home essentials
    await ApiClient.preloadSplashData();

    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;

    if (AppTheme.maintenanceMode) {
      setState(() {
        _statusIndex = 0;
        _statusList[0] = "App is under maintenance.";
      });
      _textTimer?.cancel();
      return;
    }

    _textTimer?.cancel();

    if (ApiClient.userId != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _textTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.splashBg,
      body: Stack(
        children: [
          Positioned(
            top: -80,
            left: 0,
            right: 0,
            child: Container(
              height: 460,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.75,
                  colors: [
                    AppTheme.splashGlow.withOpacity(0.55),
                    AppTheme.splashGlow.withOpacity(0.18),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  Container(
                    width: 145, height: 145,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(42),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0A2E5C), Color(0xFF061A36)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: const Color(0xFF00C2FF).withOpacity(0.45),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.splashGlow.withOpacity(0.55),
                          blurRadius: 45,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(40),
                      child: Image.asset(AppTheme.logoAsset, fit: BoxFit.contain),
                    ),
                  ),
                  const SizedBox(height: 44),
                  Text(
                    AppTheme.appName,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.splashText,
                      letterSpacing: 4.5,
                    ),
                  ),
                  const SizedBox(height: 26),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: Text(
                      _statusList[_statusIndex],
                      key: ValueKey<int>(_statusIndex),
                      style: const TextStyle(
                        color: Color(0xFF9E9E9E),
                        fontSize: 15,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  SizedBox(
                    width: 90, height: 90,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RotationTransition(
                          turns: _rotationController,
                          child: CustomPaint(
                            size: const Size(90, 90),
                            painter: _HexLoaderPainter(
                              color: AppTheme.splashText,
                              glowColor: AppTheme.splashGlow,
                            ),
                          ),
                        ),
                        Container(
                          width: 18, height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.splashText,
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.splashGlow.withOpacity(0.9),
                                blurRadius: 16,
                                spreadRadius: 3,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: Text(
                      AppTheme.versionText,
                      style: const TextStyle(
                        color: Color(0xFF5A5A5A),
                        fontSize: 12,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HexLoaderPainter extends CustomPainter {
  final Color color;
  final Color glowColor;
  _HexLoaderPainter({required this.color, required this.glowColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 3; i++) {
      final startAngle = (i * 2 * math.pi / 3) + 0.25;
      const sweepAngle = (2 * math.pi / 3) - 0.55;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 2),
        startAngle,
        sweepAngle,
        false,
        arcPaint,
      );
    }

    final hexPaint = Paint()
      ..color = color.withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    final hexPath = Path();
    final hexRadius = radius * 0.52;
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 2;
      final x = center.dx + hexRadius * math.cos(angle);
      final y = center.dy + hexRadius * math.sin(angle);
      if (i == 0) {
        hexPath.moveTo(x, y);
      } else {
        hexPath.lineTo(x, y);
      }
    }
    hexPath.close();
    canvas.drawPath(hexPath, hexPaint);
  }

  @override
  bool shouldRepaint(covariant _HexLoaderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.glowColor != glowColor;
  }
}
