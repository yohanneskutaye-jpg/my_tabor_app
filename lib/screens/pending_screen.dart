// New file. Waiting screen: shown after registering and on every app start until the decision.
// When approved: signs in automatically if the password is still in memory (same session),
// otherwise opens the login screen with the phone number filled in.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../main.dart'; // setupFCM()
import '../services/auth_provider.dart';
import '../services/registration_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'main_nav.dart';

class PendingScreen extends StatefulWidget {
  final String mobile;
  final String? password; // only available right after registering
  final String? telegramLink;
  const PendingScreen({super.key, required this.mobile, this.password, this.telegramLink});
  @override
  State<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends State<PendingScreen> {
  String _status = 'pending';
  Timer? _timer;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _check();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (_busy) return;
    final s = await RegistrationService.status(widget.mobile);
    if (!mounted || s == 'error') return;

    if (s == 'approved') {
      _busy = true;
      _timer?.cancel();
      await PendingStore.clear();
      await _enter();
      return;
    }
    if (s == 'rejected' || s == 'not_found') {
      _timer?.cancel();
      await PendingStore.clear();
    }
    setState(() => _status = s);
  }

  Future<void> _enter() async {
    final pass = widget.password;
    final nav = navigatorKey.currentState; // global key: still valid if this screen gets replaced
    if (pass != null) {
      final auth = context.read<AuthProvider>();
      final ok = await auth.login(widget.mobile, pass);
      if (ok) {
        await setupFCM(auth.currentMember?.mobile);
        nav?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainNav()), (r) => false);
        return;
      }
    }
    nav?.pushAndRemoveUntil(
      MaterialPageRoute(
          builder: (_) => LoginScreen(initialMobile: widget.mobile, notice: 'You are approved! Sign in to continue.')),
      (r) => false,
    );
  }

  Future<void> _openTelegram() async {
    final l = widget.telegramLink;
    if (l != null) await launchUrl(Uri.parse(l), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final rejected = _status == 'rejected' || _status == 'not_found';
    return Scaffold(
      appBar: AppBar(title: const Text('Registration')),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(rejected ? Icons.cancel_outlined : Icons.hourglass_top,
              size: 72, color: rejected ? TaborTheme.error : TaborTheme.accent),
          const SizedBox(height: 16),
          Text(
            rejected
                ? 'Your registration was not approved. Please contact the church office.'
                : 'Your registration is waiting for approval by the church admin and elders. This page opens the app automatically once you are approved.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 24),
          if (!rejected && widget.telegramLink != null) ...[
            const Text('Get a message on Telegram when approved:', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: _openTelegram, icon: const Icon(Icons.send), label: const Text('Connect Telegram')),
          ],
          if (rejected)
            TextButton(
              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              child: const Text('Back to login'),
            ),
        ]),
      ),
    );
  }
}
