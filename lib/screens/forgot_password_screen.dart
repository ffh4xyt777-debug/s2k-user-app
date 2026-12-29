import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/api_client.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final emailCtrl = TextEditingController();
  final otpCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();

  int _step = 0; // 0 = email, 1 = otp, 2 = show username, 3 = new password
  bool busy = false;
  bool obscure1 = true;
  bool obscure2 = true;
  String foundUsername = "";

  Future<void> _sendOtp() async {
    if (emailCtrl.text.trim().isEmpty) {
      _snack("Enter your email");
      return;
    }
    setState(() => busy = true);
    try {
      final res = await ApiClient.post("forget.php", {
        "action": "send_otp",
        "email": emailCtrl.text.trim(),
      });
      if (res['status'] == 'success') {
        setState(() => _step = 1);
        _snack("OTP sent to your email");
      } else {
        _snack(res['message'] ?? "Failed to send OTP");
      }
    } catch (_) {
      _snack("Server error");
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _verifyOtp() async {
    if (otpCtrl.text.trim().isEmpty) {
      _snack("Enter OTP");
      return;
    }
    setState(() => busy = true);
    try {
      final res = await ApiClient.post("forget.php", {
        "action": "verify_otp",
        "email": emailCtrl.text.trim(),
        "otp": otpCtrl.text.trim(),
      });
      if (res['status'] == 'success') {
        foundUsername = res['username'] ?? '';
        setState(() => _step = 2);
      } else {
        _snack(res['message'] ?? "Invalid OTP");
      }
    } catch (_) {
      _snack("Server error");
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _resetPassword() async {
    if (passCtrl.text.length < 4) {
      _snack("Password must be at least 4 characters");
      return;
    }
    if (passCtrl.text != confirmCtrl.text) {
      _snack("Passwords do not match");
      return;
    }
    setState(() => busy = true);
    try {
      final res = await ApiClient.post("forget.php", {
        "action": "reset_password",
        "email": emailCtrl.text.trim(),
        "otp": otpCtrl.text.trim(),
        "new_password": passCtrl.text,
      });
      if (res['status'] == 'success') {
        _snack("Password reset successful");
        if (mounted) Navigator.pop(context);
      } else {
        _snack(res['message'] ?? "Reset failed");
      }
    } catch (_) {
      _snack("Server error");
    }
    if (mounted) setState(() => busy = false);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _copyUsername() {
    Clipboard.setData(ClipboardData(text: foundUsername));
    _snack("Username copied");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        title: const Text("Forgot Info"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (_step == 0) {
              Navigator.pop(context);
            } else if (_step == 1) {
              setState(() => _step = 0);
            } else if (_step == 2) {
              setState(() => _step = 1);
            } else if (_step == 3) {
              setState(() => _step = 2);
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _step == 0
              ? _emailView()
              : _step == 1
                  ? _otpView()
                  : _step == 2
                      ? _usernameView()
                      : _newPasswordView(),
        ),
      ),
    );
  }

  // ───── ধাপ ০: Email ─────
  Widget _emailView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 60),
        const Text("Email",
            style: TextStyle(fontSize: 14, color: Colors.white70)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Tap to select Gmail account",
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: Icon(Icons.email, color: AppTheme.primary),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: busy ? null : _sendOtp,
            child: busy
                ? const CircularProgressIndicator(color: Colors.white)
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Send Code", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  // ───── ধাপ ১: OTP ─────
  Widget _otpView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 60),
        const Text("Enter OTP",
            style: TextStyle(fontSize: 14, color: Colors.white70)),
        const SizedBox(height: 16),
        TextField(
          controller: otpCtrl,
          keyboardType: TextInputType.number,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            letterSpacing: 12,
            fontWeight: FontWeight.bold,
          ),
          decoration: InputDecoration(
            counterText: "",
            filled: true,
            fillColor: AppTheme.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: busy ? null : _verifyOtp,
            child: busy
                ? const CircularProgressIndicator(color: Colors.white)
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Verify", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  // ───── ধাপ ২: Username দেখানো + কপি ─────
  Widget _usernameView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 50),
        const Text(
          "Copy your username, it will help you login",
          style: TextStyle(color: Colors.white70, fontSize: 15),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primary.withOpacity(0.5)),
          ),
          child: Row(
            children: [
              Icon(Icons.person, color: AppTheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  foundUsername,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.copy, color: AppTheme.primary),
                onPressed: _copyUsername,
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
        Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            height: 50,
            width: 160,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => setState(() => _step = 3),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("Next", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  SizedBox(width: 6),
                  Icon(Icons.arrow_forward),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ───── ধাপ ৩: নতুন পাসওয়ার্ড সেট ─────
  Widget _newPasswordView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 50),
        const Text("Set a new password",
            style: TextStyle(fontSize: 14, color: Colors.white70)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: passCtrl,
            obscureText: obscure1,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Enter new password",
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: Icon(Icons.lock, color: AppTheme.primary),
              suffixIcon: IconButton(
                icon: Icon(
                    obscure1 ? Icons.visibility_off : Icons.visibility,
                    color: Colors.white54),
                onPressed: () => setState(() => obscure1 = !obscure1),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text("Confirm new password",
            style: TextStyle(fontSize: 14, color: Colors.white70)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: confirmCtrl,
            obscureText: obscure2,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Confirm password",
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: Icon(Icons.lock, color: AppTheme.primary),
              suffixIcon: IconButton(
                icon: Icon(
                    obscure2 ? Icons.visibility_off : Icons.visibility,
                    color: Colors.white54),
                onPressed: () => setState(() => obscure2 = !obscure2),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: busy ? null : _resetPassword,
            child: busy
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text("Reset Password",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ),
      ],
    );
  }
}
