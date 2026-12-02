// ============================================================
// reverend_dashboard.dart — Reverend: Sermons + Church Overview
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';

class ReverendDashboard extends StatefulWidget {
  const ReverendDashboard({super.key});
  @override
  State<ReverendDashboard> createState() => _ReverendDashboardState();
}

class _ReverendDashboardState extends State<ReverendDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  @override
  void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); }
  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
        title: const Text('Reverend Dashboard'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: TaborTheme.accent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.menu_book, size: 18), text: 'Sermons'),
            Tab(icon: Icon(Icons.dashboard_outlined, size: 18), text: 'Overview'),
          ],
        ),
      ),
      body: TabBarView(controller: _tab, children: const [
        _SermonsTab(),
        _OverviewTab(),
      ]));
}

// ── Sermons Tab ───────────────────────────────────────────────────────────────
class _SermonsTab extends StatefulWidget {
  const _SermonsTab();
  @override
  State<_SermonsTab> createState() => _SermonsTabState();
}

class _SermonsTabState extends State<_SermonsTab> {
  List<Sermon> _sermons = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final s = await ApiService.getSermons();
    if (mounted) setState(() { _sermons = s; _loading = false; });
  }

  Future<void> _post() async {
    final titleCtrl     = TextEditingController();
    final contentCtrl   = TextEditingController();
    final scriptureCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Post Sermon / Message'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Sermon Title')),
            const SizedBox(height: 12),
            TextField(controller: scriptureCtrl,
                decoration: const InputDecoration(
                    labelText: 'Scripture Reference', hintText: 'e.g. John 3:16')),
            const SizedBox(height: 12),
            TextField(controller: contentCtrl, maxLines: 6,
                decoration: const InputDecoration(labelText: 'Message Content')),
          ],
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final mobile = context.read<AuthProvider>().currentMember!.mobile;
              Navigator.pop(context);
              final r = await ApiService.postSermon(
                  mobile: mobile,
                  title: titleCtrl.text.trim(),
                  content: contentCtrl.text.trim(),
                  scripture: scriptureCtrl.text.trim());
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

  Future<void> _delete(Sermon s) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Sermon?'),
        content: Text('Delete "${s.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: TaborTheme.error),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;

    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final r = await ApiService.deleteSermon(mobile: mobile, sermonId: s.id);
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
        onPressed: _post,
        backgroundColor: TaborTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Sermon', style: TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
          : RefreshIndicator(
              onRefresh: _load,
              color: TaborTheme.primary,
              child: _sermons.isEmpty
                  ? const Center(child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.menu_book_outlined, size: 64, color: TaborTheme.textLight),
                        SizedBox(height: 16),
                        Text('No sermons posted yet',
                            style: TextStyle(color: TaborTheme.textMed)),
                        SizedBox(height: 8),
                        Text('Tap + to post your first message',
                            style: TextStyle(color: TaborTheme.textLight, fontSize: 12)),
                      ],
                    ))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                      itemCount: _sermons.length,
                      itemBuilder: (_, i) {
                        final s = _sermons[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                    colors: [TaborTheme.primary, TaborTheme.primaryLight]),
                                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                              ),
                              padding: const EdgeInsets.all(16),
                              child: Row(children: [
                                Expanded(child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.title, style: const TextStyle(
                                        color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                                    if (s.scripture.isNotEmpty)
                                      Text(s.scripture, style: const TextStyle(
                                          color: TaborTheme.accent, fontSize: 12,
                                          fontStyle: FontStyle.italic)),
                                  ],
                                )),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.white54),
                                  onPressed: () => _delete(s),
                                ),
                              ]),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(s.content, style: const TextStyle(
                                    color: TaborTheme.textMed, fontSize: 13, height: 1.6)),
                                const SizedBox(height: 10),
                                Row(children: [
                                  const Icon(Icons.person_outline,
                                      size: 14, color: TaborTheme.textLight),
                                  const SizedBox(width: 4),
                                  Text(s.authorName,
                                      style: const TextStyle(fontSize: 11, color: TaborTheme.textLight)),
                                  const Spacer(),
                                  const Icon(Icons.schedule, size: 14, color: TaborTheme.textLight),
                                  const SizedBox(width: 4),
                                  Text(s.createdAt.split(' ')[0],
                                      style: const TextStyle(fontSize: 11, color: TaborTheme.textLight)),
                                ]),
                              ]),
                            ),
                          ]),
                        );
                      },
                    )));
}

// ── Overview Tab ──────────────────────────────────────────────────────────────
class _OverviewTab extends StatefulWidget {
  const _OverviewTab();
  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> {
  List<Announcement> _announcements = [];
  List<ChurchEvent> _events = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      ApiService.getAnnouncements(),
      ApiService.getEvents(),
    ]);
    if (mounted) setState(() {
      _announcements = results[0] as List<Announcement>;
      _events = results[1] as List<ChurchEvent>;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final member = context.watch<AuthProvider>().currentMember;
    if (_loading) return const Center(child: CircularProgressIndicator(color: TaborTheme.primary));

    return RefreshIndicator(
      onRefresh: _load,
      color: TaborTheme.primary,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        // Welcome banner
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [TaborTheme.primary, TaborTheme.primaryLight],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            CircleAvatar(
              radius: 30, backgroundColor: TaborTheme.accent,
              child: Text(member?.initials ?? 'R',
                  style: const TextStyle(color: TaborTheme.primary,
                      fontWeight: FontWeight.w900, fontSize: 22)),
            ),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Rev. ${member?.fullName ?? 'Reverend'}',
                  style: const TextStyle(color: Colors.white,
                      fontWeight: FontWeight.w800, fontSize: 16)),
              const Text('EECMY Tabor Congregation',
                  style: TextStyle(color: Colors.white60, fontSize: 12)),
            ])),
          ]),
        ),
        const SizedBox(height: 20),

        // Stats row
        Row(children: [
          _OvCard(label: 'Announcements', value: '${_announcements.length}',
              icon: Icons.campaign, color: TaborTheme.accent),
          const SizedBox(width: 12),
          _OvCard(label: 'Upcoming Events', value: '${_events.length}',
              icon: Icons.event, color: TaborTheme.success),
        ]),
        const SizedBox(height: 20),

        // Latest announcements
        const Text('Latest Announcements',
            style: TextStyle(fontWeight: FontWeight.w800,
                fontSize: 15, color: TaborTheme.textDark)),
        const SizedBox(height: 10),
        ..._announcements.take(3).map((a) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ListTile(
            leading: const Icon(Icons.campaign, color: TaborTheme.accent),
            title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            subtitle: Text(a.content, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11)),
          ),
        )),
        const SizedBox(height: 20),

        // Upcoming events
        const Text('Upcoming Events',
            style: TextStyle(fontWeight: FontWeight.w800,
                fontSize: 15, color: TaborTheme.textDark)),
        const SizedBox(height: 10),
        ..._events.take(3).map((e) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ListTile(
            leading: const Icon(Icons.event, color: TaborTheme.primary),
            title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            subtitle: Text(e.date, style: const TextStyle(fontSize: 11)),
          ),
        )),
      ]),
    );
  }
}

class _OvCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _OvCard({required this.label, required this.value,
      required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: color.withOpacity(0.15), blurRadius: 10)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(
              color: color, fontSize: 28, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(
              color: TaborTheme.textLight, fontSize: 11)),
        ]),
      ));
}
