// New file. "Approvals" tab used by the Admin and Elder dashboards.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../services/registration_service.dart';
import '../theme/app_theme.dart';

class ApprovalsTab extends StatefulWidget {
  const ApprovalsTab({super.key});
  @override
  State<ApprovalsTab> createState() => _ApprovalsTabState();
}

class _ApprovalsTabState extends State<ApprovalsTab> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  String get _me => context.read<AuthProvider>().currentMember!.mobile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      _items = await RegistrationService.pending(_me);
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _decide(Map<String, dynamic> m, String decision) async {
    final name = '${m['fname']} ${m['sname']}';
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(decision == 'approved' ? 'Approve $name?' : 'Reject $name?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (yes != true) return;
    final r = await RegistrationService.decide(
        approverMobile: _me, keyu: int.tryParse('${m['keyu']}') ?? 0, decision: decision);
    if (!mounted) return;
    final status = r['status'];
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(r['success'] == true
          ? (status == 'pending' ? 'Vote saved. Waiting for the other approver.' : 'Registration $status.')
          : r['message'].toString()),
      backgroundColor: r['success'] == true ? TaborTheme.success : TaborTheme.error,
    ));
    if (r['success'] == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: TaborTheme.primary));
    return RefreshIndicator(
      onRefresh: _load,
      color: TaborTheme.primary,
      child: _error != null
          ? ListView(children: [Padding(padding: const EdgeInsets.all(24), child: Text(_error!))])
          : _items.isEmpty
              ? ListView(children: const [Padding(padding: EdgeInsets.all(40), child: Center(child: Text('No pending registrations')))])
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _items.length,
                  itemBuilder: (_, i) {
                    final m = _items[i];
                    final votes = (m['votes'] as List? ?? []);
                    bool has(String t) => votes.any((v) => v['approver_type'] == t && v['decision'] == 'approved');
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${m['fname']} ${m['sname']} ${m['lname'] ?? ''}'.trim(),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          const SizedBox(height: 4),
                          Text('${m['mobile']}  •  ${m['Gender'] ?? ''}', style: const TextStyle(color: TaborTheme.textMed, fontSize: 12)),
                          Text('Ministry: ${m['ministry'] ?? 'General'}', style: const TextStyle(color: TaborTheme.textMed, fontSize: 12)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, children: [
                            Chip(label: const Text('Admin'), avatar: Icon(has('admin') ? Icons.check_circle : Icons.hourglass_empty, size: 16)),
                            Chip(label: const Text('Elder'), avatar: Icon(has('elder') ? Icons.check_circle : Icons.hourglass_empty, size: 16)),
                          ]),
                          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                            TextButton(onPressed: () => _decide(m, 'rejected'), child: const Text('Reject', style: TextStyle(color: TaborTheme.error))),
                            ElevatedButton(onPressed: () => _decide(m, 'approved'), child: const Text('Approve')),
                          ]),
                        ]),
                      ),
                    );
                  },
                ),
    );
  }
}
