import 'package:flutter/material.dart';
import '../core/theme.dart';

class WelcomeNotice extends StatefulWidget {
  final VoidCallback onContinue;
  const WelcomeNotice({super.key, required this.onContinue});

  @override
  State<WelcomeNotice> createState() => _WelcomeNoticeState();
}

class _WelcomeNoticeState extends State<WelcomeNotice> {
  final ScrollController _scrollCtrl = ScrollController();
  bool _scrolledToBottom = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >=
          _scrollCtrl.position.maxScrollExtent - 20) {
        if (!_scrolledToBottom) {
          setState(() => _scrolledToBottom = true);
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.card,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: AppTheme.primary.withOpacity(0.6), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // লোগো
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF061A36),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.55),
                    blurRadius: 28,
                    spreadRadius: 4,
                  ),
                ],
                image: const DecorationImage(
                  image: AssetImage(AppTheme.logoAsset),
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              AppTheme.welcomeTitle,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 60,
              height: 3,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),

            // স্ক্রলযোগ্য নোটিশ
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: Scrollbar(
                controller: _scrollCtrl,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    AppTheme.welcomeText.isNotEmpty
                        ? AppTheme.welcomeText
                        : "🎉 Welcome to S2K TOUR!\n\n🕒 Our app is active daily from 10:00 AM to 3:00 AM.\n\n💰 All withdrawals are completed by 2:00 AM daily.\n\n📖 Please read \"All Rules\" carefully before starting any match.\n\n⚠️ We try our best to avoid any issues, but if you face any problem, contact Support immediately.\n\n▶️ Do not sit in any slot directly after entering the room; first go to the Observer option.",
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                      height: 1.6,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (!_scrolledToBottom)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.keyboard_arrow_down, color: AppTheme.primary, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    "Scroll down to continue",
                    style: TextStyle(color: AppTheme.primary, fontSize: 12),
                  ),
                ],
              ),
            const SizedBox(height: 12),

            // Read All Button (scroll না করা পর্যন্ত নিষ্ক্রিয়)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _scrolledToBottom
                      ? AppTheme.primary
                      : const Color(0xFF1E1E1E),
                  foregroundColor: _scrolledToBottom ? Colors.white : Colors.white38,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _scrolledToBottom
                    ? () {
                        Navigator.pop(context);
                        widget.onContinue();
                      }
                    : null,
                child: Text(AppTheme.welcomeButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}