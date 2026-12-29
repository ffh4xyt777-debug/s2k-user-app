import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import 'login_screen.dart';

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

  final List<String> _statusList = [
    "Loading app data...",
    "Checking app security...",
    "Verifying server connection...",
    "Preparing tournament arena...",
  ];

  @override
  void initState() {
    super.initState();

    // ঘূর্ণায়মান লোডার অ্যানিমেশন
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // লোডিং টেক্সট সাইকেল
    _textTimer = Timer.periodic(const Duration(milliseconds: 900), (timer) {
      if (_statusIndex < _statusList.length - 1) {
        setState(() => _statusIndex++);
      }
    });

    // সেটিংস লোড ও লগইন পেজে নেভিগেট
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      final res = await ApiClient.get("settings.php");
      if (res['status'] == 'success' && res['data'] != null) {
        AppTheme.applySettings(res['data']);
      }
    } catch (_) {}

    await Future.delayed(const Duration(milliseconds: 3600));
    if (!mounted) return;

    if (AppTheme.maintenanceMode) {
      setState(() {
        _statusIndex = 0;
        _statusList[0] = "App is under maintenance. Please try later.";
      });
      _textTimer?.cancel();
      return;
    }

    _textTimer?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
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
          // উপরের দিকের পার্পল গ্লো ইফেক্ট (স্ক্রিনশটের মতো)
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

                  // ফিক্সড লোগো (সেন্টার)
                  Container(
                    width: 145,
                    height: 145,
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
                      child: Image.asset(
                        AppTheme.logoAsset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  const SizedBox(height: 44),

                  // ফিক্সড অ্যাপ নাম: S2K TOUR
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

                  // ডাইনামিক লোডিং টেক্সট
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

                  // ঘূর্ণায়মান হেক্সাগন-গোল লোডার (স্ক্রিনশটের মতো)
                  SizedBox(
                    width: 90,
                    height: 90,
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
                          width: 18,
                          height: 18,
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

                  // ভার্সন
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

// কাস্টম হেক্সাগন + গোল আর্ক লোডার পেইন্টার
class _HexLoaderPainter extends CustomPainter {
  final Color color;
  final Color glowColor;

  _HexLoaderPainter({required this.color, required this.glowColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // বাইরের গোল আর্ক (মাঝখানে ফাঁকা)
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    // ৩টি আর্ক সেগমেন্ট (ঘুরলে গোল রিং ভাঙা ভাঙা দেখাবে)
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

    // ভেতরের হেক্সাগন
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