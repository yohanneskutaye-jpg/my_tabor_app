// ============================================================
// church_accounts_screen.dart — View church bank accounts
// Members can see and copy account info. No payments.
// ============================================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class ChurchAccountsScreen extends StatefulWidget {
  const ChurchAccountsScreen({super.key});
  @override
  State<ChurchAccountsScreen> createState() => _ChurchAccountsScreenState();
}

class _ChurchAccountsScreenState extends State<ChurchAccountsScreen> {
  List<ChurchAccount> _accounts = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final a = await ApiService.getChurchAccounts();
    if (mounted) setState(() { _accounts = a; _loading = false; });
  }

  void _copy(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copied!'),
          backgroundColor: TaborTheme.success,
          duration: const Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Church Accounts'),
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: _load)
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
        : _accounts.isEmpty
            ? const Center(child: Text('No accounts added yet',
                style: TextStyle(color: TaborTheme.textMed)))
            : RefreshIndicator(
                onRefresh: _load,
                color: TaborTheme.primary,
                child: Column(children: [
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: TaborTheme.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Row(children: [
                      Icon(Icons.info_outline,
                          size: 16, color: TaborTheme.primary),
                      SizedBox(width: 8),
                      Expanded(child: Text(
                          'Tap any account number to copy it. Payments are made directly to the church.',
                          style: TextStyle(
                              fontSize: 12, color: TaborTheme.primary,
                              fontWeight: FontWeight.w500))),
                    ]),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _accounts.length,
                      itemBuilder: (_, i) {
                        final a = _accounts[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4))]),
                          child: Column(children: [
                            // Header
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                  color: TaborTheme.primary,
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(18))),
                              child: Row(children: [
                                const Icon(Icons.account_balance,
                                    color: Colors.white, size: 22),
                                const SizedBox(width: 10),
                                Expanded(child: Text(a.bankName,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15))),
                              ]),
                            ),
                            // Details
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(children: [
                                if (a.accountName.isNotEmpty)
                                  _Row(label: 'Account Name',
                                      value: a.accountName, onCopy: null),
                                if (a.accountNumber.isNotEmpty)
                                  _Row(label: 'Account Number',
                                      value: a.accountNumber,
                                      onCopy: () => _copy(
                                          a.accountNumber, 'Account number')),
                                if (a.mobileMoney.isNotEmpty)
                                  _Row(label: 'Mobile Money',
                                      value: a.mobileMoney,
                                      onCopy: () => _copy(
                                          a.mobileMoney, 'Mobile money number')),
                                if (a.notes.isNotEmpty)
                                  _Row(label: 'Notes',
                                      value: a.notes, onCopy: null),
                              ]),
                            ),
                          ]),
                        );
                      },
                    ),
                  ),
                ]),
              ),
  );
}

class _Row extends StatelessWidget {
  final String label, value;
  final VoidCallback? onCopy;
  const _Row({required this.label, required this.value, required this.onCopy});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(
              fontSize: 10, color: TaborTheme.textLight,
              fontWeight: FontWeight.w600)),
          Text(value, style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700,
              color: TaborTheme.textDark)),
        ],
      )),
      if (onCopy != null)
        GestureDetector(
          onTap: onCopy,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: TaborTheme.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8)),
            child: const Row(children: [
              Icon(Icons.copy, size: 14, color: TaborTheme.primary),
              SizedBox(width: 4),
              Text('Copy', style: TextStyle(
                  fontSize: 11, color: TaborTheme.primary,
                  fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
    ]),
  );
}
