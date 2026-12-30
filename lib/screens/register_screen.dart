import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
import '../core/user_message.dart';
import '../core/app_language.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final userCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  bool agree = false;
  bool obscure1 = true;
  bool obscure2 = true;
  bool busy = false;

  Future<Map<String, String>> _getDeviceInfo() async {
    final info = await DeviceInfoPlugin().androidInfo;

    final raw =
        "${info.id}-${info.model}-${info.board}-${info.manufacturer}-${info.fingerprint}";

    final fingerprint =
        sha256.convert(utf8.encode(raw)).toString();

    return {
      'device_id': info.id,
      'device_fingerprint': fingerprint,
    };
  }

  void _toggleLanguage() async {
    final newLang = AppLanguage.current == 'en' ? 'bn' : 'en';
    await AppLanguage.setLanguage(newLang);
    setState(() {});
  }

  void _showEmailSheet() {
    final tempCtrl = TextEditingController(text: emailCtrl.text);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.email, color: AppTheme.primary),
                const SizedBox(width: 8),
                Text(AppLanguage.t('email'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: tempCtrl,
                keyboardType: TextInputType.emailAddress,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "example@gmail.com",
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: Icon(Icons.alternate_email, color: AppTheme.primary),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  final email = tempCtrl.text.trim();
                  if (email.isEmpty || !email.contains('@')) {
                    UserMessage.show(context, "Please enter a valid email", type: 'error');
                    return;
                  }
                  setState(() => emailCtrl.text = email);
                  Navigator.pop(ctx);
                },
                child: const Text("Use This Email",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _register() async {
    final username = userCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    final password = passCtrl.text;

    if (!agree) {
      UserMessage.show(context, "Please agree to Rules & Policy", type: 'error');
      return;
    }
    if (username.length < 5) {
      UserMessage.show(context, "Username must be at least 5 characters", type: 'error');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      UserMessage.show(context, "Please enter a valid email", type: 'error');
      return;
    }
    if (phone.length != 11) {
      UserMessage.show(context, "Phone number must be exactly 11 digits", type: 'error');
      return;
    }
    if (password.length < 6) {
      UserMessage.show(context, "Password must be at least 6 characters", type: 'error');
      return;
    }
    if (password != confirmCtrl.text) {
      UserMessage.show(context, "Passwords do not match", type: 'error');
      return;
    }

    setState(() => busy = true);
    try {
      final deviceInfo = await _getDeviceInfo();
      final res = await ApiClient.post("register.php", {
        "username": username,
        "email": email,
        "phone": phone,
        "password": password,
        "device_id": deviceInfo['device_id'],
        "device_fingerprint": deviceInfo['device_fingerprint'],
      });

      if (res['status'] == 'success') {
        UserMessage.show(context, "Registration successful! Please login.", type: 'success');
        await Future.delayed(const Duration(milliseconds: 1200));
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => LoginScreen(prefillUser: username, prefillPass: password),
          ),
        );
      } else {
        UserMessage.show(context, res['message'] ?? "Registration failed", type: 'error');
      }
    } catch (_) {
      UserMessage.show(context, "Server connection error", type: 'error');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLanguage.t;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            children: [
              // ভাষা পরিবর্তন বাটন
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: _toggleLanguage,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E0E0E),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.primary.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.language, size: 16, color: AppTheme.primary),
                        const SizedBox(width: 6),
                        Text(t('lang_label'), style: const TextStyle(fontSize: 13, color: Colors.white70)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Logo
              Container(
                width: 95, height: 95,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF061A36),
                  border: Border.all(color: const Color(0xFF00C2FF).withOpacity(0.4), width: 1.2),
                  boxShadow: [
                    BoxShadow(color: AppTheme.primary.withOpacity(0.5), blurRadius: 45, spreadRadius: 6),
                  ],
                  image: DecorationImage(image: AssetImage(AppTheme.logoAsset), fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 18),

              Text(
                t('create_account'),
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppTheme.accentText),
              ),
              const SizedBox(height: 6),
              Text(t('start_journey'), style: const TextStyle(color: Colors.white54, fontSize: 14)),
              const SizedBox(height: 24),

              _label(t('username')),
              _input(
                userCtrl,
                t('enter_username'),
                Icons.person,
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
              ),
              const SizedBox(height: 14),

              _label(t('email')),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _showEmailSheet,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(Icons.email, color: AppTheme.primary),
                      ),
                      Expanded(
                        child: TextField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: t('tap_gmail'),
                            hintStyle: const TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _showEmailSheet,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Icon(Icons.arrow_drop_down, color: Colors.white54),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              _label(t('phone')),
              Container(
                decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF101B3A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text("+88", style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                    ),
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(11),
                        ],
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: t('enter_phone'),
                          hintStyle: const TextStyle(color: Colors.white38),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              _label(t('password')),
              _input(
                passCtrl,
                t('enter_password'),
                Icons.lock,
                obscure: obscure1,
                suffix: IconButton(
                  icon: Icon(obscure1 ? Icons.visibility_off : Icons.visibility, color: Colors.white54),
                  onPressed: () => setState(() => obscure1 = !obscure1),
                ),
              ),
              const SizedBox(height: 14),

              _label(t('confirm_password')),
              _input(
                confirmCtrl,
                t('confirm_password_hint'),
                Icons.lock,
                obscure: obscure2,
                suffix: IconButton(
                  icon: Icon(obscure2 ? Icons.visibility_off : Icons.visibility, color: Colors.white54),
                  onPressed: () => setState(() => obscure2 = !obscure2),
                ),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  SizedBox(
                    width: 24, height: 24,
                    child: Checkbox(
                      value: agree,
                      activeColor: AppTheme.primary,
                      onChanged: (v) => setState(() => agree = v ?? false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t('agree_rules'),
                      style: const TextStyle(fontSize: 13, color: Colors.white70),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: busy ? null : _register,
                  child: busy
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(t('register'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(t('already_account'), style: const TextStyle(color: Colors.white54)),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Text(t('sign_in'), style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                AppTheme.versionText,
                style: const TextStyle(color: Colors.white24, fontSize: 11, letterSpacing: 2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(t, style: const TextStyle(fontSize: 13, color: Colors.white70)),
        ),
      );

  Widget _input(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffix,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Container(
      decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(12)),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38),
          prefixIcon: Icon(icon, color: AppTheme.primary),
          suffixIcon: suffix,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        ),
      ),
    );
  }
}
