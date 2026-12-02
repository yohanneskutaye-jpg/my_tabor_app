// New file. Member self-registration form.
import 'package:flutter/material.dart';
import '../services/registration_service.dart';
import '../theme/app_theme.dart';
import 'pending_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _fname = TextEditingController();
  final _sname = TextEditingController();
  final _lname = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  String? _gender;
  int? _subgroupId; // null = general member
  List<Map<String, dynamic>> _groups = [];
  bool _busy = false;
  bool _hide = true;

  @override
  void initState() {
    super.initState();
    RegistrationService.ministries().then((g) {
      if (mounted) setState(() => _groups = g);
    });
  }

  @override
  void dispose() {
    for (final c in [_fname, _sname, _lname, _mobile, _email, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final mobile = _mobile.text.trim();
    final r = await RegistrationService.register({
      'fname': _fname.text.trim(),
      'sname': _sname.text.trim(),
      'lname': _lname.text.trim().isEmpty ? null : _lname.text.trim(),
      'Gender': _gender,
      'mobile': mobile,
      'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
      'password': _pass.text,
      'subgroup_id': _subgroupId,
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(r.message), backgroundColor: TaborTheme.error));
      return;
    }
    await PendingStore.save(mobile);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => PendingScreen(mobile: mobile, password: _pass.text, telegramLink: r.telegramLink),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            TextFormField(controller: _fname, decoration: const InputDecoration(labelText: 'First name'), validator: _req),
            const SizedBox(height: 12),
            TextFormField(controller: _sname, decoration: const InputDecoration(labelText: "Father's name"), validator: _req),
            const SizedBox(height: 12),
            TextFormField(controller: _lname, decoration: const InputDecoration(labelText: "Grandfather's name")),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _gender,
              decoration: const InputDecoration(labelText: 'Gender'),
              items: const [
                DropdownMenuItem(value: 'Male', child: Text('Male')),
                DropdownMenuItem(value: 'Female', child: Text('Female')),
              ],
              onChanged: (v) => setState(() => _gender = v),
              validator: (v) => v == null ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _mobile,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone Number', hintText: '09xxxxxxxx'),
              validator: (v) => RegExp(r'^(\+?251|0)?[79]\d{8}$').hasMatch((v ?? '').replaceAll(' ', ''))
                  ? null
                  : 'Enter a valid Ethiopian phone number',
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email (optional)')),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              value: _subgroupId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Which ministry do you serve in?'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('General member (not serving yet)')),
                for (final g in _groups)
                  for (final m in (g['ministries'] as List))
                    DropdownMenuItem<int?>(
                      value: int.tryParse('${m['id']}'),
                      child: Text('${g['category']} - ${m['name']}', overflow: TextOverflow.ellipsis),
                    ),
              ],
              onChanged: (v) => setState(() => _subgroupId = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pass,
              obscureText: _hide,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: (v) => (v ?? '').length < 6 ? 'At least 6 characters' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pass2,
              obscureText: _hide,
              decoration: const InputDecoration(labelText: 'Confirm password'),
              validator: (v) => v != _pass.text ? 'Passwords do not match' : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Register'),
            ),
          ]),
        ),
      ),
    );
  }
}
