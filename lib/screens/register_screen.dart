import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../core/theme.dart';
import '../core/api_client.dart';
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
  bool loadingAccounts = false;

  Future<String> _getDeviceId() async {
    final plugin = DeviceInfoPlugin();
    final android = await plugin.androidInfo;
    return android.id;
  }

  void _showFloatingMessage(String msg, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: success ? const Color(0xFF143D14) : const Color(0xFF3D1414),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Icon(success ? Icons.check_circle : Icons.error_outline,
                color: success ? Colors.greenAccent : Colors.redAccent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(msg, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectGmailAccount() async {
    setState(() => loadingAccounts = true);
    try {
      final googleSignIn = GoogleSignIn(scopes: ['email']);
      await googleSignIn.signOut();
      final account = await googleSignIn.signIn();
      if (account != null && account.email.isNotEmpty) {
        setState(() => emailCtrl.text = account.email);
      }
    } catch (_) {
      _showFloatingMessage("Could not load Gmail accounts");
    }
    if (mounted) setState(() => loadingAccounts = false);
  }

  Future<void> _register() async {
    final username = userCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    final password = passCtrl.text;

    if (!agree) {
      _showFloatingMessage("Please agree to Rules & Policy");
      return;
    }
    if (username.length < 5) {
      _showFloatingMessage("Username must be at least 5 characters");
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      _showFloatingMessage("Please enter a valid email");
      return;
    }
    if (phone.length != 11) {
      _showFloatingMessage("Phone number must be exactly 11 digits");
      return;
    }
    if (password.length < 6) {
      _showFloatingMessage("Password must be at least 6 characters");
      return;
    }
    if (password != confirmCtrl.text) {
      _showFloatingMessage("Passwords do not match");
      return;
    }

    setState(() => busy = true);
    try {
      final deviceId = await _getDeviceId();
      final res = await ApiClient.post("register.php", {
        "username": username,
        "email": email,
        "phone": phone,
        "password": password,
        "device_id": deviceId,
      });

      if (res['status'] == 'success') {
        _showFloatingMessage("Registration successful! Please login.", success: true);
        await Future.delayed(const Duration(milliseconds: 1200));
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => LoginScreen(prefillUser: username, prefillPass: password),
          ),
        );
      } else {
        _showFloatingMessage(res['message'] ?? "Registration failed");
      }
    } catch (_) {
      _showFloatingMessage("Server connection error");
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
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
                      const Text("Bangla", style: TextStyle(fontSize: 13, color: Colors.white70)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              Container(
                width: 95, height: 95,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF061A36),
                  border: Border.all(color: const Color(0xFF00C2FF).withOpacity(0.4), width: 1.2),
                  boxShadow: [
                    BoxShadow(color: AppTheme.primary.withOpacity(0.5), blurRadius: 45, spreadRadius: 6),
                  ],
                  image: const DecorationImage(image: AssetImage(AppTheme.logoAsset), fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 18),

              Text(
                "Create an account",
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppTheme.accentText),
              ),
              const SizedBox(height: 6),
              const Text("Start your journey with us", style: TextStyle(color: Colors.white54, fontSize: 14)),
              const SizedBox(height: 24),

              _label("Username"),
              _input(
                userCtrl,
                "Enter your username",
                Icons.person,
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
              ),
              const SizedBox(height: 14),

              _label("Email"),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: loadingAccounts ? null : _selectGmailAccount,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(Icons.email, color: AppTheme.primary),
                      ),
                      Expanded(
                        child: TextField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: "Tap to select Gmail account",
                            hintStyle: TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      if (loadingAccounts)
                        const Padding(
                          padding: EdgeInsets.all(10),
                          child: SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54),
                          ),
                        )
                      else
                        GestureDetector(
                          onTap: loadingAccounts ? null : _selectGmailAccount,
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

              _label("Phone Number"),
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
                        decoration: const InputDecoration(
                          hintText: "Enter 11-digit number",
                          hintStyle: TextStyle(color: Colors.white38),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              _label("Password"),
              _input(
                passCtrl,
                "Enter your password",
                Icons.lock,
                obscure: obscure1,
                suffix: IconButton(
                  icon: Icon(obscure1 ? Icons.visibility_off : Icons.visibility, color: Colors.white54),
                  onPressed: () => setState(() => obscure1 = !obscure1),
                ),
              ),
              const SizedBox(height: 14),

              _label("Confirm Password"),
              _input(
                confirmCtrl,
                "Confirm your password",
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
                  const Expanded(
                    child: Text(
                      "I agree to all Rules, Regulations and Policy",
                      style: TextStyle(fontSize: 13, color: Colors.white70),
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
                      : const Text("Register", style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Already have an account? ", style: TextStyle(color: Colors.white54)),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Text("Sign In", style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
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
