// ============================================================
// give_screen.dart — Giving Screen (Offering / Tithe / Gift)
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class GiveScreen extends StatefulWidget {
  const GiveScreen({super.key});
  @override
  State<GiveScreen> createState() => _GiveScreenState();
}

class _GiveScreenState extends State<GiveScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List<BankAccount> _accounts = [];
  bool _loadingAccounts = true;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _loadAccounts();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    final a = await ApiService.getBankAccounts();
    if (mounted) setState(() { _accounts = a; _loadingAccounts = false; });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: const Text('Give to Church'),
          bottom: TabBar(
              controller: _tab,
              indicatorColor: TaborTheme.accent,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white54,
              labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 13),
              tabs: const [
                Tab(text: 'Offering'),
                Tab(text: 'Tithe'),
                Tab(text: 'Special Gift'),
              ])),
      body: _loadingAccounts
          ? const Center(
              child:
                  CircularProgressIndicator(color: TaborTheme.primary))
          : TabBarView(controller: _tab, children: [
              _GiveForm(type: 'Offering', accounts: _accounts),
              _GiveForm(type: 'Tithe', accounts: _accounts),
              _GiveForm(type: 'Giving', accounts: _accounts),
            ]));
}

class _GiveForm extends StatefulWidget {
  final String type;
  final List<BankAccount> accounts;
  const _GiveForm({required this.type, required this.accounts});
  @override
  State<_GiveForm> createState() => _GiveFormState();
}

class _GiveFormState extends State<_GiveForm> {
  final _amountCtrl  = TextEditingController();
  final _trcodeCtrl  = TextEditingController();
  final _purposeCtrl = TextEditingController();
  bool _loading = false;
  bool _success = false;
  String? _errorMsg;
  String? _successMsg;
  BankAccount? _selected;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _trcodeCtrl.dispose();
    _purposeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = _amountCtrl.text.trim();
    final trcode = _trcodeCtrl.text.trim();

    if (amount.isEmpty || trcode.isEmpty) {
      setState(() => _errorMsg = 'Please fill in amount and transaction code');
      return;
    }

    setState(() {
      _loading = true;
      _errorMsg = null;
      _success = false;
      _successMsg = null;
    });

    final mobile =
        context.read<AuthProvider>().currentMember?.mobile ?? '';

    Map<String, dynamic> result;

    if (widget.type == 'Tithe') {
      result = await ApiService.submitTithe(
          mobile: mobile, amount: amount, trcode: trcode);
    } else if (widget.type == 'Offering') {
      result = await ApiService.submitOffering(
          mobile: mobile, amount: amount, trcode: trcode);
    } else {
      final purpose = _purposeCtrl.text.trim();
      if (purpose.isEmpty) {
        setState(() {
          _loading = false;
          _errorMsg = 'Please enter the purpose for your special gift';
        });
        return;
      }
      result = await ApiService.submitGiving(
          mobile: mobile,
          amount: amount,
          trcode: trcode,
          purpose: purpose);
    }

    if (mounted) {
      setState(() {
        _loading = false;
        _success = result['success'] == true;
        _successMsg = result['message']?.toString();
        _errorMsg = _success ? null : (result['message']?.toString() ?? 'Submission failed. Please try again.');
      });

      if (_success) {
        _amountCtrl.clear();
        _trcodeCtrl.clear();
        _purposeCtrl.clear();
        _selected = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child:
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header banner
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [TaborTheme.primary, TaborTheme.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            const Icon(Icons.volunteer_activism_rounded,
                color: Colors.white, size: 40),
            const SizedBox(width: 16),
            Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(widget.type,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
              const Text('Give generously & cheerfully',
                  style:
                      TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ]),
        ),

        const SizedBox(height: 20),

        // Bank account selector
        if (widget.accounts.isNotEmpty) ...[
          const Text('Select Payment Account',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: TaborTheme.textDark)),
          const SizedBox(height: 10),
          ...widget.accounts.map((a) => GestureDetector(
              onTap: () => setState(() => _selected = a),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _selected?.id == a.id
                      ? TaborTheme.primary.withOpacity(0.08)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: _selected?.id == a.id
                          ? TaborTheme.primary
                          : Colors.grey.shade200,
                      width: _selected?.id == a.id ? 2 : 1),
                ),
                child: Row(children: [
                  Icon(Icons.account_balance,
                      color: _selected?.id == a.id
                          ? TaborTheme.primary
                          : TaborTheme.textLight,
                      size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(a.bankName,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                      Text('${a.accountNumber} · ${a.branch}',
                          style: const TextStyle(
                              color: TaborTheme.textMed,
                              fontSize: 11)),
                    ]),
                  ),
                  if (_selected?.id == a.id)
                    const Icon(Icons.check_circle,
                        color: TaborTheme.primary),
                ]),
              ))),
          const SizedBox(height: 12),
        ],

        // Amount
        TextField(
            controller: _amountCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
                labelText: 'Amount (ETB)',
                prefixIcon: Icon(Icons.attach_money,
                    color: TaborTheme.primary))),
        const SizedBox(height: 14),

        // Transaction code
        TextField(
            controller: _trcodeCtrl,
            decoration: const InputDecoration(
                labelText: 'Transaction / Reference Code',
                prefixIcon: Icon(Icons.receipt_long,
                    color: TaborTheme.primary),
                hintText: 'Bank ref or mobile money code')),
        const SizedBox(height: 14),

        // Purpose (only for Special Gift)
        if (widget.type == 'Giving') ...[
          TextField(
              controller: _purposeCtrl,
              decoration: const InputDecoration(
                  labelText: 'Purpose / Project',
                  prefixIcon:
                      Icon(Icons.church, color: TaborTheme.primary),
                  hintText: 'e.g. Building Fund, Mission...')),
          const SizedBox(height: 14),
        ],

        const SizedBox(height: 6),

        // Error message
        if (_errorMsg != null)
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
                  color: TaborTheme.error, size: 20),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(_errorMsg!,
                      style: const TextStyle(
                          color: TaborTheme.error,
                          fontWeight: FontWeight.w600,
                          fontSize: 13))),
            ]),
          ),

        // Success message
        if (_success)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: TaborTheme.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: TaborTheme.success.withOpacity(0.3))),
            child: Row(children: [
              const Icon(Icons.check_circle,
                  color: TaborTheme.success, size: 20),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(
                      _successMsg ??
                          'Thank you! Your giving has been recorded.',
                      style: const TextStyle(
                          color: TaborTheme.success,
                          fontWeight: FontWeight.w600,
                          fontSize: 13))),
            ]),
          ),

        // Submit button
        SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _submit,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send_rounded),
              label: Text(_loading
                  ? 'Submitting...'
                  : 'Submit ${widget.type}'),
            )),

        const SizedBox(height: 16),
        const Center(
            child: Text(
                '"Each of you should give what you have decided\nin your heart to give" — 2 Cor 9:7',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: TaborTheme.textLight,
                    fontSize: 12,
                    fontStyle: FontStyle.italic))),
      ]));
}
