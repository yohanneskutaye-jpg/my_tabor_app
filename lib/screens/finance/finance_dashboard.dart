// ============================================================
// finance_dashboard.dart — Finance: Giving Records & Bank Accounts
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';

class FinanceDashboard extends StatefulWidget {
  const FinanceDashboard({super.key});
  @override
  State<FinanceDashboard> createState() => _FinanceDashboardState();
}

class _FinanceDashboardState extends State<FinanceDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() { super.initState(); _tab = TabController(length: 3, vsync: this); }
  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
        title: const Text('Finance Dashboard'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: TaborTheme.accent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.bar_chart, size: 18), text: 'Summary'),
            Tab(icon: Icon(Icons.receipt_long, size: 18), text: 'Records'),
            Tab(icon: Icon(Icons.account_balance, size: 18), text: 'Banks'),
          ],
        ),
      ),
      body: TabBarView(controller: _tab, children: const [
        _SummaryTab(),
        _RecordsTab(),
        _BanksTab(),
      ]));
}

// ── Summary Tab ───────────────────────────────────────────────────────────────
class _SummaryTab extends StatefulWidget {
  const _SummaryTab();
  @override
  State<_SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends State<_SummaryTab> {
  FinanceSummary? _summary;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final s = await ApiService.getFinanceSummary(mobile);
    if (mounted) setState(() { _summary = s; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: TaborTheme.primary));
    if (_summary == null) return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.cloud_off, size: 64, color: TaborTheme.textLight),
        const SizedBox(height: 16),
        const Text('Could not load summary', style: TextStyle(color: TaborTheme.textMed)),
        const SizedBox(height: 16),
        ElevatedButton(onPressed: _load, child: const Text('Retry')),
      ]),
    );

    final s = _summary!;
    return RefreshIndicator(
      onRefresh: _load,
      color: TaborTheme.primary,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        // Grand total card
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [TaborTheme.primary, TaborTheme.primaryLight],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.all(Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Text('Total Church Giving',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 8),
            Text('ETB ${s.grand.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.white,
                    fontSize: 36, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text('${s.titheCount + s.offeringCount + s.givingCount} total transactions',
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 20),

        // Breakdown cards
        Row(children: [
          Expanded(child: _StatCard(
              label: 'Tithe',
              amount: s.titheTotal,
              count: s.titheCount,
              icon: Icons.church,
              color: TaborTheme.primary)),
          const SizedBox(width: 12),
          Expanded(child: _StatCard(
              label: 'Offering',
              amount: s.offeringTotal,
              count: s.offeringCount,
              icon: Icons.volunteer_activism,
              color: TaborTheme.success)),
        ]),
        const SizedBox(height: 12),
        _StatCard(
            label: 'Special Gifts',
            amount: s.givingTotal,
            count: s.givingCount,
            icon: Icons.card_giftcard,
            color: const Color(0xFF6C63FF),
            wide: true),
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final double amount;
  final int count;
  final IconData icon;
  final Color color;
  final bool wide;
  const _StatCard({required this.label, required this.amount, required this.count,
      required this.icon, required this.color, this.wide = false});

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: color.withOpacity(0.15), blurRadius: 12, offset: const Offset(0,4))]),
      child: wide
          ? Row(children: [
              Container(padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
                  child: Icon(icon, color: color, size: 26)),
              const SizedBox(width: 16),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(color: TaborTheme.textLight, fontSize: 12)),
                Text('ETB ${amount.toStringAsFixed(2)}',
                    style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w900)),
                Text('$count transactions',
                    style: const TextStyle(color: TaborTheme.textLight, fontSize: 11)),
              ]),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: color, size: 22)),
              const SizedBox(height: 12),
              Text(label, style: const TextStyle(color: TaborTheme.textLight, fontSize: 12)),
              const SizedBox(height: 4),
              Text('ETB ${amount.toStringAsFixed(2)}',
                  style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w900)),
              Text('$count records',
                  style: const TextStyle(color: TaborTheme.textLight, fontSize: 11)),
            ]));
}

// ── Records Tab ───────────────────────────────────────────────────────────────
class _RecordsTab extends StatefulWidget {
  const _RecordsTab();
  @override
  State<_RecordsTab> createState() => _RecordsTabState();
}

class _RecordsTabState extends State<_RecordsTab> {
  List<GivingRecord> _records = [];
  String _filter = 'All';
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final result = await ApiService.getAllGivingRecords(mobile);
    if (mounted) setState(() {
      _records = result['records'] as List<GivingRecord>;
      _loading = false;
    });
  }

  List<GivingRecord> get _filtered => _filter == 'All'
      ? _records
      : _records.where((r) => r.type == _filter).toList();

  Color _typeColor(String type) {
    switch (type) {
      case 'Tithe':        return TaborTheme.primary;
      case 'Offering':     return TaborTheme.success;
      case 'Special Gift': return const Color(0xFF6C63FF);
      default:             return TaborTheme.textMed;
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: ['All', 'Tithe', 'Offering', 'Special Gift'].map((f) {
              final active = f == _filter;
              return GestureDetector(
                onTap: () => setState(() => _filter = f),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                      color: active ? TaborTheme.primary : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: active ? TaborTheme.primary : Colors.grey.shade200)),
                  child: Text(f, style: TextStyle(
                      color: active ? Colors.white : TaborTheme.textMed,
                      fontWeight: FontWeight.w600, fontSize: 12)),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: TaborTheme.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) {
                      final r = _filtered[i];
                      final c = _typeColor(r.type);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          leading: Container(width: 40, height: 40,
                              decoration: BoxDecoration(color: c.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Icon(Icons.volunteer_activism, color: c, size: 20)),
                          title: Row(children: [
                            Text(r.type, style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13, color: c)),
                            if (r.mobile.isNotEmpty) ...[
                              const Text(' · ', style: TextStyle(color: TaborTheme.textLight)),
                              Text(r.mobile, style: const TextStyle(
                                  fontSize: 11, color: TaborTheme.textMed)),
                            ],
                          ]),
                          subtitle: Text(r.payTime, style: const TextStyle(
                              fontSize: 11, color: TaborTheme.textLight)),
                          trailing: Text('ETB ${r.amount}', style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14)),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ]);
}

// ── Banks Tab ─────────────────────────────────────────────────────────────────
class _BanksTab extends StatefulWidget {
  const _BanksTab();
  @override
  State<_BanksTab> createState() => _BanksTabState();
}

class _BanksTabState extends State<_BanksTab> {
  List<BankAccount> _banks = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final b = await ApiService.getBankAccounts();
    if (mounted) setState(() { _banks = b; _loading = false; });
  }

  Future<void> _add() async {
    final nameCtrl = TextEditingController();
    final numCtrl  = TextEditingController();
    final branchCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Bank Account'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Bank Name')),
          const SizedBox(height: 10),
          TextField(controller: numCtrl, decoration: const InputDecoration(labelText: 'Account Number')),
          const SizedBox(height: 10),
          TextField(controller: branchCtrl, decoration: const InputDecoration(labelText: 'Branch')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final mobile = context.read<AuthProvider>().currentMember!.mobile;
              Navigator.pop(context);
              final r = await ApiService.addBankAccount(
                  mobile: mobile, bankName: nameCtrl.text.trim(),
                  accountNumber: numCtrl.text.trim(), branch: branchCtrl.text.trim());
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(r['message']?.toString() ?? 'Done'),
                  backgroundColor: r['success'] == true ? TaborTheme.success : TaborTheme.error,
                ));
                if (r['success'] == true) _load();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BankAccount b) async {
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final r = await ApiService.deleteBankAccount(mobile: mobile, bankId: b.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r['message']?.toString() ?? 'Done'),
        backgroundColor: r['success'] == true ? TaborTheme.success : TaborTheme.error,
      ));
      if (r['success'] == true) _load();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: TaborTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Bank', style: TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
          : RefreshIndicator(
              onRefresh: _load,
              color: TaborTheme.primary,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                itemCount: _banks.length,
                itemBuilder: (_, i) {
                  final b = _banks[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: Container(width: 44, height: 44,
                          decoration: BoxDecoration(
                              color: TaborTheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.account_balance, color: TaborTheme.primary)),
                      title: Text(b.bankName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text('${b.accountNumber} · ${b.branch}',
                          style: const TextStyle(fontSize: 11, color: TaborTheme.textMed)),
                      trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: TaborTheme.error),
                          onPressed: () => _delete(b)),
                    ),
                  );
                },
              ),
            ));
}
