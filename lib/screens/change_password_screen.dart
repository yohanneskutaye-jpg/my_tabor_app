// ============================================================
// change_password_screen.dart
// Members can change their own password.
// Call it from your Profile/Settings screen:
//   Navigator.push(context, MaterialPageRoute(
//       builder: (_) => const ChangePasswordScreen()));
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../theme/app_theme.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl     = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _showCurrent = false;
  bool _showNew     = false;
  bool _showConfirm = false;
  bool _saving      = false;
  String? _errorMsg;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_newCtrl.text.trim() == _currentCtrl.text.trim()) {
      setState(() => _errorMsg = 'New password must be different from the current password.');
      return;
    }

    setState(() { _saving = true; _errorMsg = null; });

    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final r = await ApiService.changeOwnPassword(
      mobile:          mobile,
      currentPassword: _currentCtrl.text.trim(),
      newPassword:     _newCtrl.text.trim(),
    );

    if (mounted) {
      setState(() => _saving = false);
      if (r['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Password changed successfully!'),
          backgroundColor: TaborTheme.success,
        ));
        Navigator.pop(context);
      } else {
        setState(() =>
            _errorMsg = r['message']?.toString() ?? 'Failed to change password.');
      }
    }
  }

  Widget _passwordField({
    required TextEditingController ctrl,
    required String label,
    required bool show,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        obscureText: !show,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.lock_outline, color: TaborTheme.primary),
          suffixIcon: IconButton(
            icon: Icon(show ? Icons.visibility : Icons.visibility_off,
                color: TaborTheme.textMed, size: 20),
            onPressed: onToggle,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Change Password')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Icon + description
          Center(
            child: Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                  color: TaborTheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle),
              child: const Icon(Icons.lock_person_rounded,
                  color: TaborTheme.primary, size: 36),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Keep your account secure by using a strong,\nunique password.',
              textAlign: TextAlign.center,
              style: TextStyle(color: TaborTheme.textMed, fontSize: 13, height: 1.5),
            ),
          ),
          const SizedBox(height: 28),

          // Error banner
          if (_errorMsg != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                  color: TaborTheme.error.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: TaborTheme.error.withOpacity(0.3))),
              child: Row(children: [
                const Icon(Icons.error_outline, color: TaborTheme.error, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(_errorMsg!,
                    style: const TextStyle(
                        color: TaborTheme.error, fontSize: 13,
                        fontWeight: FontWeight.w600))),
              ]),
            ),
          ],

          // Current password
          _passwordField(
            ctrl: _currentCtrl,
            label: 'Current Password',
            show: _showCurrent,
            onToggle: () => setState(() => _showCurrent = !_showCurrent),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your current password' : null,
          ),

          const Divider(height: 8),
          const SizedBox(height: 8),

          // New password
          _passwordField(
            ctrl: _newCtrl,
            label: 'New Password',
            show: _showNew,
            onToggle: () => setState(() => _showNew = !_showNew),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Enter a new password';
              if (v.trim().length < 6) return 'Password must be at least 6 characters';
              return null;
            },
          ),

          // Confirm new password
          _passwordField(
            ctrl: _confirmCtrl,
            label: 'Confirm New Password',
            show: _showConfirm,
            onToggle: () => setState(() => _showConfirm = !_showConfirm),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Please confirm your new password';
              if (v.trim() != _newCtrl.text.trim()) return 'Passwords do not match';
              return null;
            },
          ),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.check_circle_outline),
              label: Text(_saving ? 'Saving...' : 'Change Password'),
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ),
        ]),
      ),
    ),
  );
}