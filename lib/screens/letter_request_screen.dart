// ============================================================
// letter_request_screen.dart — Letter Request Screen
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class LetterRequestScreen extends StatefulWidget {
  const LetterRequestScreen({super.key});
  @override
  State<LetterRequestScreen> createState() => _LetterRequestScreenState();
}

class _LetterRequestScreenState extends State<LetterRequestScreen> {
  String _type = 'Membership Certificate';
  final _purposeCtrl = TextEditingController();
  bool _loading = false;
  bool _submitted = false;
  String? _errorMsg;
  String? _responseMsg;

  final _types = [
    'Membership Certificate',
    'Recommendation Letter',
    'Baptism Certificate',
    'Good Standing Letter',
    'Transfer Letter',
    'Other',
  ];

  @override
  void dispose() {
    _purposeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final purpose = _purposeCtrl.text.trim();
    if (purpose.isEmpty) {
      setState(() =>
          _errorMsg = 'Please describe the purpose of your request');
      return;
    }

    setState(() {
      _loading = true;
      _errorMsg = null;
    });

    final member = context.read<AuthProvider>().currentMember;
    final result = await ApiService.submitLetterRequest(LetterRequest(
      memberName: member?.fullName ?? '',
      memberMobile: member?.mobile ?? '',
      letterType: _type,
      purpose: purpose,
      requestDate: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    ));

    if (mounted) {
      setState(() {
        _loading = false;
        if (result['success'] == true) {
          _submitted = true;
          _responseMsg = result['message']?.toString();
        } else {
          _errorMsg = result['message']?.toString() ??
              'Failed to submit request. Please try again.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Request a Letter')),
      body: _submitted
          ? _SuccessView(message: _responseMsg)
          : _FormView(
              type: _type,
              types: _types,
              ctrl: _purposeCtrl,
              loading: _loading,
              errorMsg: _errorMsg,
              onType: (v) => setState(() {
                _type = v!;
                _errorMsg = null;
              }),
              onSubmit: _submit));
}

class _FormView extends StatelessWidget {
  final String type;
  final List<String> types;
  final TextEditingController ctrl;
  final bool loading;
  final String? errorMsg;
  final ValueChanged<String?> onType;
  final VoidCallback onSubmit;

  const _FormView({
    required this.type,
    required this.types,
    required this.ctrl,
    required this.loading,
    required this.errorMsg,
    required this.onType,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child:
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Info banner
        Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: TaborTheme.primary.withOpacity(0.07),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: TaborTheme.primary.withOpacity(0.2))),
            child: const Row(children: [
              Icon(Icons.info_outline, color: TaborTheme.primary),
              SizedBox(width: 10),
              Expanded(
                  child: Text(
                      'Your request will be reviewed by the church office and processed within 3–5 business days.',
                      style: TextStyle(
                          color: TaborTheme.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500))),
            ])),
        const SizedBox(height: 24),

        const Text('Letter Type',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: TaborTheme.textDark)),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.5),
          itemCount: types.length,
          itemBuilder: (_, i) {
            final t = types[i];
            final active = t == type;
            return GestureDetector(
              onTap: () => onType(t),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                    color: active ? TaborTheme.primary : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: active
                            ? TaborTheme.primary
                            : Colors.grey.shade200)),
                child: Center(
                    child: Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(t,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: active
                                    ? Colors.white
                                    : TaborTheme.textMed,
                                fontWeight: FontWeight.w600,
                                fontSize: 12)))),
              ),
            );
          },
        ),
        const SizedBox(height: 24),

        const Text('Purpose / Details',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: TaborTheme.textDark)),
        const SizedBox(height: 10),
        TextField(
            controller: ctrl,
            maxLines: 4,
            decoration: const InputDecoration(
                hintText:
                    'Describe why you need this letter and where it will be submitted...')),

        const SizedBox(height: 16),

        // Error message
        if (errorMsg != null)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: TaborTheme.error.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: TaborTheme.error.withOpacity(0.3))),
            child: Row(children: [
              const Icon(Icons.error_outline,
                  color: TaborTheme.error, size: 18),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(errorMsg!,
                      style: const TextStyle(
                          color: TaborTheme.error, fontSize: 13))),
            ]),
          ),

        const SizedBox(height: 12),

        SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: loading ? null : onSubmit,
              icon: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send_rounded),
              label: Text(loading ? 'Submitting...' : 'Submit Request'),
            )),
      ]));
}

class _SuccessView extends StatelessWidget {
  final String? message;
  const _SuccessView({this.message});

  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
            Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                    color: TaborTheme.success.withOpacity(0.12),
                    shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded,
                    color: TaborTheme.success, size: 56)),
            const SizedBox(height: 24),
            const Text('Request Submitted!',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: TaborTheme.textDark)),
            const SizedBox(height: 12),
            Text(
                message ??
                    'Your letter request has been sent to the church office. It will be ready within 3–5 business days.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: TaborTheme.textMed,
                    fontSize: 14,
                    height: 1.6)),
            const SizedBox(height: 32),
            ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to Home')),
          ])));
}
