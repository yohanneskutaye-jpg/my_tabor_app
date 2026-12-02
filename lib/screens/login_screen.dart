// ============================================================
// login_screen.dart — Member Login Screen
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_provider.dart';
import '../theme/app_theme.dart';
import 'main_nav.dart';
import '../main.dart'; // for setupFCM()
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final String? initialMobile; // set after a registration is approved
  final String? notice;
  const LoginScreen({super.key, this.initialMobile, this.notice});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _mobileCtrl = TextEditingController();
  final _passCtrl   = TextEditingController();
  bool _obscure    = true;
  bool _rememberMe = false;

  // ── SharedPreferences keys ─────────────────────────────────
  static const _kRememberMe = 'remember_me';
  static const _kSavedPhone = 'saved_phone';
  static const _kSavedPass  = 'saved_pass';
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset>  _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
            begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
    _loadSavedCredentials().then((_) {
      if (widget.initialMobile != null && mounted) {
        setState(() => _mobileCtrl.text = widget.initialMobile!);
      }
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _mobileCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Load saved credentials on startup ─────────────────────
  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    // Security: a password is never kept on the phone. Wipe any copy saved by older versions.
    await prefs.remove(_kSavedPass);
    final remember = prefs.getBool(_kRememberMe) ?? false;
    if (remember) {
      final phone = prefs.getString(_kSavedPhone) ?? '';
      if (mounted) {
        setState(() {
          _rememberMe = true;
          _mobileCtrl.text = phone;
        });
      }
    }
  }

  // ── Persist or clear saved credentials ────────────────────
  Future<void> _saveCredentials(String phone, String pass) async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setBool(_kRememberMe, true);
      await prefs.setString(_kSavedPhone, phone);
    } else {
      await prefs.remove(_kRememberMe);
      await prefs.remove(_kSavedPhone);
      await prefs.remove(_kSavedPass);
    }
  }

  Future<void> _login() async {
    // NOTE: do NOT call clearError() here — it calls notifyListeners()
    // while isLoggedIn is still false, causing _AuthGate to push a fresh
    // LoginScreen on top of this one (the "reload" bug). The login()
    // method already clears the error internally.

    final mobile = _mobileCtrl.text.trim();
    final pass   = _passCtrl.text.trim();

    if (mobile.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please enter phone number and password'),
          backgroundColor: TaborTheme.error));
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok   = await auth.login(mobile, pass);
    if (ok && mounted) {
      // Save or clear credentials based on Remember Me toggle
      await _saveCredentials(mobile, pass);

      await setupFCM(auth.currentMember?.mobile);

      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const MainNav()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [TaborTheme.primary, Color(0xFF131A4F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: SizedBox(
              height: MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top,
              child: Column(
                children: [
                  const SizedBox(height: 44),

                  // ── Logo & Title ──────────────────────────────────────
                  FadeTransition(
                    opacity: _fadeAnim,
                    child: Column(
                      children: [
                        // ✅ Real Tabor Church Logo
                        Container(
                          width: 118,
                          height: 118,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 40,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(10),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: Image.asset(
                              'assets/images/tabor_logo.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'TABOR',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 7),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'EECMY Mekaneyesus · Hawassa',
                          style: TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                              letterSpacing: 1.5),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 36),

                  // ── Login Card ────────────────────────────────────────
                  Expanded(
                    child: SlideTransition(
                      position: _slideAnim,
                      child: FadeTransition(
                        opacity: _fadeAnim,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(38)),
                          ),
                          padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Welcome Back',
                                style: TextStyle(
                                    color: TaborTheme.textDark,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Sign in to your member account',
                                style: TextStyle(
                                    color: TaborTheme.textMed, fontSize: 13),
                              ),
                              const SizedBox(height: 28),

                              // Phone
                              TextField(
                                controller: _mobileCtrl,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Phone Number',
                                  prefixIcon: Icon(Icons.phone_outlined,
                                      color: TaborTheme.primary),
                                  hintText: '09xxxxxxxx',
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Password
                              TextField(
                                controller: _passCtrl,
                                obscureText: _obscure,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _login(),
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_outline,
                                      color: TaborTheme.primary),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: TaborTheme.textLight,
                                    ),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),

                              // ── Remember Me ──────────────────────────────
                              Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: _rememberMe,
                                      activeColor: TaborTheme.primary,
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(4)),
                                      onChanged: (val) =>
                                          setState(() => _rememberMe = val ?? false),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _rememberMe = !_rememberMe),
                                    child: const Text(
                                      'Remember my phone number',
                                      style: TextStyle(
                                          color: TaborTheme.textMed,
                                          fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              if (widget.notice != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Text(widget.notice!,
                                      style: const TextStyle(
                                          color: TaborTheme.success,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13)),
                                ),

                              // Error message from API
                              Consumer<AuthProvider>(
                                builder: (_, auth, __) => auth.error != null
                                    ? Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: TaborTheme.error
                                              .withOpacity(0.08),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                              color: TaborTheme.error
                                                  .withOpacity(0.3)),
                                        ),
                                        child: Row(children: [
                                          const Icon(Icons.error_outline,
                                              color: TaborTheme.error, size: 18),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(auth.error!,
                                                style: const TextStyle(
                                                    color: TaborTheme.error,
                                                    fontSize: 13)),
                                          ),
                                        ]),
                                      )
                                    : const SizedBox.shrink(),
                              ),

                              const SizedBox(height: 26),

                              // Login Button
                              Consumer<AuthProvider>(
                                builder: (_, auth, __) => SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: auth.isLoading ? null : _login,
                                    child: auth.isLoading
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2))
                                        : const Text('Sign In'),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),
                              Center(
                                child: TextButton(
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => const RegisterScreen())),
                                  child: const Text(
                                    'New member? Register here',
                                    style: TextStyle(
                                        color: TaborTheme.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}