// ============================================================
// secretary_dashboard.dart — Secretary: Letter Requests + Announcements
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';

class SecretaryDashboard extends StatefulWidget {
  const SecretaryDashboard({super.key});
  @override
  State<SecretaryDashboard> createState() => _SecretaryDashboardState();
}

class _SecretaryDashboardState extends State<SecretaryDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  @override
  void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); }
  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
        title: const Text('Secretary Dashboard'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: TaborTheme.accent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.assignment, size: 18), text: 'Letters'),
            Tab(icon: Icon(Icons.campaign, size: 18), text: 'Notices'),
          ],
        ),
      ),
      body: TabBarView(controller: _tab, children: const [
        _LettersTab(),
        _SecNoticesTab(),
      ]));
}

// ── Letters Tab ───────────────────────────────────────────────────────────────
class _LettersTab extends StatefulWidget {
  const _LettersTab();
  @override
  State<_LettersTab> createState() => _LettersTabState();
}

class _LettersTabState extends State<_LettersTab> {
  List<LetterRequest> _requests = [];
  Map<String, dynamic> _counts = {};
  String _statusFilter = '';
  bool _loading = true;

  static const _statuses = ['', 'Pending', 'Processing', 'Ready', 'Delivered', 'Rejected'];
  static const _statusLabels = ['All', 'Pending', 'Processing', 'Ready', 'Delivered', 'Rejected'];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final result = await ApiService.getAllLetterRequests(mobile: mobile, status: _statusFilter);
    if (mounted) setState(() {
      _requests = result['requests'] as List<LetterRequest>;
      _counts   = result['counts'] as Map<String, dynamic>;
      _loading  = false;
    });
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'Pending':    return Colors.orange;
      case 'Processing': return TaborTheme.primary;
      case 'Ready':      return TaborTheme.success;
      case 'Delivered':  return Colors.grey;
      case 'Rejected':   return TaborTheme.error;
      default:           return TaborTheme.textLight;
    }
  }

  Future<void> _update(LetterRequest req) async {
    String selected = req.status;
    final noteCtrl = TextEditingController(text: req.adminNote);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Update: ${req.letterType}'),
        content: StatefulBuilder(builder: (ctx, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Member: ${req.memberName}',
                style: const TextStyle(color: TaborTheme.textMed, fontSize: 12)),
            Text('Purpose: ${req.purpose}',
                style: const TextStyle(color: TaborTheme.textMed, fontSize: 12)),
            const Divider(height: 20),
            const Text('Status', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8,
              children: ['Pending', 'Processing', 'Ready', 'Delivered', 'Rejected'].map((s) {
                final active = s == selected;
                return GestureDetector(
                  onTap: () => set(() => selected = s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: active ? _statusColor(s) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _statusColor(s))),
                    child: Text(s, style: TextStyle(
                        color: active ? Colors.white : _statusColor(s),
                        fontWeight: FontWeight.w600, fontSize: 12)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(controller: noteCtrl, maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Note to member (optional)',
                    border: OutlineInputBorder())),
          ],
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Update')),
        ],
      ),
    );

    if (confirmed != true) return;

    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final r = await ApiService.updateLetterStatus(
        mobile: mobile, requestId: req.id,
        status: selected, note: noteCtrl.text.trim());

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r['message']?.toString() ?? 'Done'),
        backgroundColor: r['success'] == true ? TaborTheme.success : TaborTheme.error,
      ));
      if (r['success'] == true) _load();
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        // Summary pills
        if (_counts.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Row(
              children: _counts.entries.map((e) {
                final c = _statusColor(e.key);
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                      color: c.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c.withOpacity(0.3))),
                  child: Text('${e.key}: ${e.value}',
                      style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
                );
              }).toList(),
            ),
          ),

        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: List.generate(_statuses.length, (i) {
              final active = _statuses[i] == _statusFilter;
              return GestureDetector(
                onTap: () { setState(() => _statusFilter = _statuses[i]); _load(); },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                      color: active ? TaborTheme.primary : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: active ? TaborTheme.primary : Colors.grey.shade200)),
                  child: Text(_statusLabels[i], style: TextStyle(
                      color: active ? Colors.white : TaborTheme.textMed,
                      fontWeight: FontWeight.w600, fontSize: 12)),
                ),
              );
            }),
          ),
        ),

        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: TaborTheme.primary,
                  child: _requests.isEmpty
                      ? const Center(child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.assignment_outlined, size: 64, color: TaborTheme.textLight),
                            SizedBox(height: 16),
                            Text('No letter requests', style: TextStyle(color: TaborTheme.textMed)),
                          ],
                        ))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: _requests.length,
                          itemBuilder: (_, i) {
                            final r = _requests[i];
                            final c = _statusColor(r.status);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              child: InkWell(
                                onTap: () => _update(r),
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(children: [
                                      Expanded(child: Text(r.letterType,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                            color: c.withOpacity(0.12),
                                            borderRadius: BorderRadius.circular(20)),
                                        child: Text(r.status,
                                            style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
                                      ),
                                    ]),
                                    const SizedBox(height: 6),
                                    Text('${r.memberName} · ${r.memberMobile}',
                                        style: const TextStyle(fontSize: 12, color: TaborTheme.textMed)),
                                    Text(r.purpose, maxLines: 2, overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12, color: TaborTheme.textLight)),
                                    if (r.adminNote.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text('Note: ${r.adminNote}',
                                          style: const TextStyle(fontSize: 11, color: TaborTheme.primary,
                                              fontStyle: FontStyle.italic)),
                                    ],
                                    const SizedBox(height: 4),
                                    Text(r.createdAt, style: const TextStyle(
                                        fontSize: 10, color: TaborTheme.textLight)),
                                  ]),
                                ),
                              ),
                            );
                          },
                        ),
                ),
        ),
      ]);
}

// ── Secretary Notices Tab ─────────────────────────────────────────────────────
class _SecNoticesTab extends StatefulWidget {
  const _SecNoticesTab();
  @override
  State<_SecNoticesTab> createState() => _SecNoticesTabState();
}

class _SecNoticesTabState extends State<_SecNoticesTab> {
  List<Announcement> _list = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final a = await ApiService.getAnnouncements();
    if (mounted) setState(() { _list = a; _loading = false; });
  }

  Future<void> _add() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Post Announcement'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
          const SizedBox(height: 12),
          TextField(controller: contentCtrl, maxLines: 4,
              decoration: const InputDecoration(labelText: 'Content')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final mobile = context.read<AuthProvider>().currentMember!.mobile;
              Navigator.pop(context);
              final r = await ApiService.postAnnouncement(
                  mobile: mobile, title: titleCtrl.text.trim(),
                  content: contentCtrl.text.trim());
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(r['message']?.toString() ?? 'Done'),
                  backgroundColor: r['success'] == true ? TaborTheme.success : TaborTheme.error,
                ));
                if (r['success'] == true) _load();
              }
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: TaborTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Notice', style: TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
          : RefreshIndicator(
              onRefresh: _load,
              color: TaborTheme.primary,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                itemCount: _list.length,
                itemBuilder: (_, i) {
                  final a = _list[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: Container(width: 44, height: 44,
                          decoration: BoxDecoration(
                              color: TaborTheme.accent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.campaign, color: TaborTheme.accent, size: 22)),
                      title: Text(a.title,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text(a.content, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: TaborTheme.textMed)),
                    ),
                  );
                },
              ),
            ));
}
