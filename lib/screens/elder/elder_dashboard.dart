// ============================================================
// elder_dashboard.dart — Church Elder Dashboard
// Same permissions as Reverend
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../approvals_tab.dart';

class ElderDashboard extends StatefulWidget {
  const ElderDashboard({super.key});
  @override
  State<ElderDashboard> createState() => _ElderDashboardState();
}

class _ElderDashboardState extends State<ElderDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Church Elder'),
      bottom: TabBar(
        controller: _tab,
        indicatorColor: TaborTheme.accent,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white54,
        tabs: const [
          Tab(icon: Icon(Icons.menu_book, size: 18), text: 'Sermons'),
          Tab(icon: Icon(Icons.dashboard, size: 18), text: 'Overview'),
          Tab(icon: Icon(Icons.how_to_reg, size: 18), text: 'Approvals'),
        ],
      ),
    ),
    body: TabBarView(controller: _tab, children: const [
      _SermonsTab(),
      _OverviewTab(),
      ApprovalsTab(),
    ]),
  );
}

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

  Future<void> _add() async {
    final titleCtrl = TextEditingController();
    final scriptCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    String type = 'Sermon';

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Post Spiritual Message'),
        content: SingleChildScrollView(child: StatefulBuilder(
          builder: (ctx, set) => Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: ['Sermon','Bible Teaching','Devotion',
                  'Spiritual Message','Announcement']
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => set(() => type = v!),
            ),
            const SizedBox(height: 12),
            TextField(controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Title')),
            const SizedBox(height: 12),
            TextField(controller: scriptCtrl,
                decoration: const InputDecoration(labelText: 'Scripture (e.g. John 3:16)')),
            const SizedBox(height: 12),
            TextField(controller: contentCtrl, maxLines: 4,
                decoration: const InputDecoration(labelText: 'Message')),
          ]),
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final mobile = context.read<AuthProvider>().currentMember!.mobile;
              Navigator.pop(context);
              final r = await ApiService.postSermon(
                  mobile: mobile, title: titleCtrl.text.trim(),
                  scripture: scriptCtrl.text.trim(),
                  content: contentCtrl.text.trim(), type: type);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(r['message']?.toString() ?? 'Done'),
                  backgroundColor: r['success'] == true
                      ? TaborTheme.success : TaborTheme.error,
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
      label: const Text('New Message', style: TextStyle(color: Colors.white)),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
        : RefreshIndicator(
            onRefresh: _load,
            color: TaborTheme.primary,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              itemCount: _sermons.length,
              itemBuilder: (_, i) {
                final s = _sermons[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: TaborTheme.accent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8)),
                          child: Text(s.type,
                              style: const TextStyle(
                                  fontSize: 10, color: TaborTheme.accent,
                                  fontWeight: FontWeight.w700)),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: TaborTheme.error, size: 18),
                          onPressed: () async {
                            final mobile = context.read<AuthProvider>()
                                .currentMember!.mobile;
                            await ApiService.deleteSermon(
                                mobile: mobile, sermonId: s.id);
                            _load();
                          },
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Text(s.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                      if (s.scripture.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(s.scripture,
                            style: const TextStyle(
                                color: TaborTheme.accent,
                                fontWeight: FontWeight.w600, fontSize: 12)),
                      ],
                      const SizedBox(height: 8),
                      Text(s.content,
                          maxLines: 3, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, color: TaborTheme.textMed)),
                    ]),
                  ),
                );
              },
            ),
          ),
  );
}

class _OverviewTab extends StatefulWidget {
  const _OverviewTab();
  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> {
  List<Announcement> _notices = [];
  List<ChurchEvent> _events = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final results = await Future.wait([
      ApiService.getAnnouncements(),
      ApiService.getEvents(),
    ]);
    if (mounted) setState(() {
      _notices = results[0] as List<Announcement>;
      _events  = results[1] as List<ChurchEvent>;
      _loading  = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final member = context.read<AuthProvider>().currentMember!;
    final initials =
        '${member.fname.isNotEmpty ? member.fname[0] : ''}${member.lname.isNotEmpty ? member.lname[0] : ''}'.toUpperCase();

    return _loading
        ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Welcome
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [TaborTheme.primary, Color(0xFF2E3F9E)]),
                    borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    child: Text(initials,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800, fontSize: 20)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Church Elder', style: TextStyle(
                          color: Colors.white.withOpacity(0.7), fontSize: 12)),
                      Text(member.fullName, style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800, fontSize: 16)),
                    ],
                  )),
                ]),
              ),
              const SizedBox(height: 20),
              // Stats
              Row(children: [
                _Stat(label: 'Notices', value: _notices.length.toString(),
                    icon: Icons.campaign, color: TaborTheme.primary),
                const SizedBox(width: 12),
                _Stat(label: 'Events', value: _events.length.toString(),
                    icon: Icons.event, color: TaborTheme.accent),
              ]),
              const SizedBox(height: 20),
              // Latest notices
              const Text('Latest Announcements',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 10),
              ..._notices.take(3).map((a) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.campaign, color: TaborTheme.primary),
                  title: Text(a.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                  subtitle: Text(a.content,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11)),
                ),
              )),
            ]),
          );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _Stat({required this.label, required this.value,
      required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10, offset: const Offset(0, 3))]),
      child: Row(children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w900, color: color)),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: TaborTheme.textMed)),
        ]),
      ]),
    ),
  );
}
