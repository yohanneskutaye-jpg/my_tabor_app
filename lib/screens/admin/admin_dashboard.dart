// ============================================================
// admin_dashboard.dart — FIXED VERSION
// Changes:
//   1. AdminFamilyGroupsTab._addMember → search + multi-select picker
//      (same _MemberPickerDialog already used for subgroups)
//   2. _MemberManageTab → "Reset Password" button per member
//   3. AdminCategoriesTab._addMemberToSubgroup → search + multi-select
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../approvals_tab.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 7, vsync: this);
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: TaborTheme.accent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          isScrollable: true,
          tabAlignment: TabAlignment.center,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.people, size: 18), text: 'Members'),
            Tab(icon: Icon(Icons.event, size: 18), text: 'Events'),
            Tab(icon: Icon(Icons.campaign, size: 18), text: 'Notices'),
            Tab(icon: Icon(Icons.person_add, size: 18), text: 'Manage'),
            Tab(icon: Icon(Icons.family_restroom, size: 18), text: 'Families'),
            Tab(icon: Icon(Icons.category, size: 18), text: 'Groups'),
            Tab(icon: Icon(Icons.how_to_reg, size: 18), text: 'Approvals'),
          ],
        ),
      ),
      body: TabBarView(controller: _tab, children: const [
        _MembersTab(),
        _EventsTab(),
        _AnnouncementsTab(),
        _MemberManageTab(),
        AdminFamilyGroupsTab(),
        AdminCategoriesTab(),
        ApprovalsTab(),
      ]));
}

// ══════════════════════════════════════════════════════════════════════════════
// Shared: Searchable Multi-Select Member Picker Dialog
// Used by both AdminFamilyGroupsTab and AdminCategoriesTab
// ══════════════════════════════════════════════════════════════════════════════
Future<List<Member>?> showMemberPickerDialog({
  required BuildContext context,
  required List<Member> available,
  required String title,
  bool multiSelect = true,
}) {
  return showDialog<List<Member>>(
    context: context,
    builder: (_) => _MemberPickerDialog(
      available: available,
      title: title,
      multiSelect: multiSelect,
    ),
  );
}

class _MemberPickerDialog extends StatefulWidget {
  final List<Member> available;
  final String title;
  final bool multiSelect;
  const _MemberPickerDialog({
    required this.available,
    required this.title,
    required this.multiSelect,
  });
  @override
  State<_MemberPickerDialog> createState() => _MemberPickerDialogState();
}

class _MemberPickerDialogState extends State<_MemberPickerDialog> {
  final _search = TextEditingController();
  final _selected = <String>{};
  List<Member> _filtered = [];

  @override
  void initState() {
    super.initState();
    _filtered = widget.available;
    _search.addListener(_filter);
  }

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  void _filter() {
    final q = _search.text.toLowerCase();
    setState(() {
      _filtered = q.isEmpty
          ? widget.available
          : widget.available
              .where((m) =>
                  m.fullName.toLowerCase().contains(q) ||
                  m.mobile.contains(q))
              .toList();
    });
  }

  void _toggle(Member m) {
    setState(() {
      if (!widget.multiSelect) {
        _selected..clear()..add(m.mobile);
      } else {
        _selected.contains(m.mobile)
            ? _selected.remove(m.mobile)
            : _selected.add(m.mobile);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedMembers =
        widget.available.where((m) => _selected.contains(m.mobile)).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: Column(children: [
        // Header + search
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 12, 14),
          decoration: const BoxDecoration(
            color: TaborTheme.primary,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(widget.title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white70),
                onPressed: () => Navigator.pop(context),
              ),
            ]),
            const SizedBox(height: 10),
            TextField(
              controller: _search,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search by name or phone...',
                hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 20),
                filled: true,
                fillColor: Colors.white.withOpacity(0.15),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none),
              ),
            ),
          ]),
        ),

        // Selected chips (multi-select only)
        if (_selected.isNotEmpty && widget.multiSelect)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: TaborTheme.primary.withOpacity(0.05),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: selectedMembers
                  .map((m) => Chip(
                        label: Text(m.fname,
                            style: const TextStyle(fontSize: 11)),
                        deleteIcon: const Icon(Icons.close, size: 14),
                        onDeleted: () => _toggle(m),
                        backgroundColor: TaborTheme.primary.withOpacity(0.12),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ))
                  .toList(),
            ),
          ),

        // Member list
        Expanded(
          child: widget.available.isEmpty
              ? const Center(
                  child: Text('All members already added.',
                      style: TextStyle(color: TaborTheme.textMed)))
              : _filtered.isEmpty
                  ? const Center(
                      child: Text('No members match your search.',
                          style: TextStyle(color: TaborTheme.textMed)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) {
                        final m = _filtered[i];
                        final isSel = _selected.contains(m.mobile);
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isSel
                                ? TaborTheme.primary
                                : TaborTheme.primary.withOpacity(0.12),
                            child: Text(m.initials,
                                style: TextStyle(
                                    color: isSel
                                        ? Colors.white
                                        : TaborTheme.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12)),
                          ),
                          title: Text(m.fullName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13)),
                          subtitle: Text(m.mobile,
                              style: const TextStyle(
                                  fontSize: 11, color: TaborTheme.textMed)),
                          trailing: widget.multiSelect
                              ? Checkbox(
                                  value: isSel,
                                  onChanged: (_) => _toggle(m),
                                  activeColor: TaborTheme.primary,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4)),
                                )
                              : Radio<String>(
                                  value: m.mobile,
                                  groupValue: _selected.isEmpty
                                      ? null
                                      : _selected.first,
                                  onChanged: (_) => _toggle(m),
                                  activeColor: TaborTheme.primary,
                                ),
                          onTap: () => _toggle(m),
                          selected: isSel,
                          selectedTileColor:
                              TaborTheme.primary.withOpacity(0.05),
                        );
                      },
                    ),
        ),

        // Footer actions
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade200))),
          child: Row(children: [
            Text(
              widget.multiSelect
                  ? '${_selected.length} selected'
                  : (_selected.isEmpty ? 'None selected' : '1 selected'),
              style:
                  const TextStyle(color: TaborTheme.textMed, fontSize: 12),
            ),
            const Spacer(),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _selected.isEmpty
                  ? null
                  : () => Navigator.pop(
                      context,
                      widget.available
                          .where((m) => _selected.contains(m.mobile))
                          .toList()),
              icon: const Icon(Icons.check, size: 16),
              label: Text(widget.multiSelect ? 'Add Selected' : 'Select'),
              style: ElevatedButton.styleFrom(
                backgroundColor: TaborTheme.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    TaborTheme.primary.withOpacity(0.3),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ── Members Tab (assign roles) ────────────────────────────────────────────────
class _MembersTab extends StatefulWidget {
  const _MembersTab();
  @override
  State<_MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends State<_MembersTab> {
  List<Member> _members = [];
  bool _loading = true;
  final _search = TextEditingController();
  List<Member> _filtered = [];

  @override
  void initState() { super.initState(); _load(); _search.addListener(_filter); }
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final m = await ApiService.getMembers();
    if (mounted) setState(() { _members = m; _filtered = m; _loading = false; });
  }

  void _filter() {
    final q = _search.text.toLowerCase();
    setState(() => _filtered = _members
        .where((m) => m.fullName.toLowerCase().contains(q) || m.mobile.contains(q))
        .toList());
  }

  Future<void> _assignRole(Member member) async {
    final admin = context.read<AuthProvider>().currentMember;
    String selected = member.role.name;
    final confirmed = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Assign Role — ${member.fullName}'),
        content: StatefulBuilder(builder: (ctx, set) => Column(
          mainAxisSize: MainAxisSize.min,
          children: ['member', 'admin', 'finance', 'secretary', 'reverend', 'elder']
              .map((r) => RadioListTile<String>(
                    title: Text(roleFromString(r).label,
                        style: const TextStyle(fontSize: 13)),
                    value: r, groupValue: selected,
                    activeColor: TaborTheme.primary,
                    onChanged: (v) => set(() => selected = v!),
                  ))
              .toList(),
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, selected),
              child: const Text('Assign')),
        ],
      ),
    );
    if (confirmed == null || confirmed == member.role.name) return;
    final result = await ApiService.assignRole(
        adminMobile: admin!.mobile,
        targetMobile: member.mobile,
        role: confirmed);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result['message']?.toString() ?? 'Done'),
        backgroundColor: result['success'] == true ? TaborTheme.success : TaborTheme.error,
      ));
      if (result['success'] == true) _load();
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _search,
            decoration: const InputDecoration(
              hintText: 'Search members...',
              prefixIcon: Icon(Icons.search, color: TaborTheme.primary),
            ),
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
                      final m = _filtered[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: TaborTheme.primary.withOpacity(0.15),
                            child: Text(m.initials,
                                style: const TextStyle(
                                    color: TaborTheme.primary, fontWeight: FontWeight.w800)),
                          ),
                          title: Text(m.fullName,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          subtitle: Text(m.mobile,
                              style: const TextStyle(fontSize: 11, color: TaborTheme.textMed)),
                          trailing: _RoleBadge(m.role),
                          onTap: () => _assignRole(m),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ]);
}

// ── Events Tab ────────────────────────────────────────────────────────────────
class _EventsTab extends StatefulWidget {
  const _EventsTab();
  @override
  State<_EventsTab> createState() => _EventsTabState();
}

class _EventsTabState extends State<_EventsTab> {
  List<ChurchEvent> _events = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final e = await ApiService.getEvents();
    if (mounted) setState(() { _events = e; _loading = false; });
  }

  Future<void> _addEvent() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    DateTime picked = DateTime.now();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Post New Event'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Event Title')),
            const SizedBox(height: 12),
            TextField(controller: contentCtrl, maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description')),
            const SizedBox(height: 12),
            StatefulBuilder(builder: (ctx, set) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today, color: TaborTheme.primary),
              title: Text('${picked.year}-${picked.month.toString().padLeft(2,'0')}-${picked.day.toString().padLeft(2,'0')}'),
              onTap: () async {
                final d = await showDatePicker(context: ctx,
                    initialDate: picked,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)));
                if (d != null) set(() => picked = d);
              },
            )),
          ],
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final mobile = context.read<AuthProvider>().currentMember!.mobile;
              final date = '${picked.year}-${picked.month.toString().padLeft(2,'0')}-${picked.day.toString().padLeft(2,'0')}';
              Navigator.pop(context);
              final r = await ApiService.postEvent(
                  mobile: mobile, title: titleCtrl.text.trim(),
                  date: date, content: contentCtrl.text.trim());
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

  Future<void> _delete(ChurchEvent e) async {
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final r = await ApiService.deleteEvent(mobile: mobile, eventId: e.id);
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
        onPressed: _addEvent,
        backgroundColor: TaborTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Event', style: TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
          : RefreshIndicator(
              onRefresh: _load,
              color: TaborTheme.primary,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                itemCount: _events.length,
                itemBuilder: (_, i) {
                  final e = _events[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                            color: TaborTheme.primary,
                            borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.event, color: Colors.white, size: 22),
                      ),
                      title: Text(e.title,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text(e.date,
                          style: const TextStyle(fontSize: 11, color: TaborTheme.textMed)),
                      trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: TaborTheme.error),
                          onPressed: () => _delete(e)),
                    ),
                  );
                },
              ),
            ));
}

// ── Announcements Tab ─────────────────────────────────────────────────────────
class _AnnouncementsTab extends StatefulWidget {
  const _AnnouncementsTab();
  @override
  State<_AnnouncementsTab> createState() => _AnnouncementsTabState();
}

class _AnnouncementsTabState extends State<_AnnouncementsTab> {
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
          TextField(controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title')),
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

  Future<void> _delete(Announcement a) async {
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final r = await ApiService.deleteAnnouncement(
        mobile: mobile, announcementId: a.id);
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
                      leading: Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                            color: TaborTheme.accent,
                            borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.campaign, color: Colors.white, size: 22),
                      ),
                      title: Text(a.title,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text(a.content,
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: TaborTheme.textMed)),
                      trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: TaborTheme.error),
                          onPressed: () => _delete(a)),
                    ),
                  );
                },
              ),
            ));
}

// ══════════════════════════════════════════════════════════════════════════════
// ── Manage Members Tab — UPDATED: Reset Password button added ─────────────────
// ══════════════════════════════════════════════════════════════════════════════
class _MemberManageTab extends StatefulWidget {
  const _MemberManageTab();
  @override
  State<_MemberManageTab> createState() => _MemberManageTabState();
}

class _MemberManageTabState extends State<_MemberManageTab> {
  List<Member> _members = [];
  List<Member> _filtered = [];
  bool _loading = true;
  final _search = TextEditingController();

  @override
  void initState() { super.initState(); _load(); _search.addListener(_filter); }
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final m = await ApiService.getMembers();
    if (mounted) setState(() { _members = m; _filtered = m; _loading = false; });
  }

  void _filter() {
    final q = _search.text.toLowerCase();
    setState(() => _filtered = _members
        .where((m) => m.fullName.toLowerCase().contains(q) || m.mobile.contains(q))
        .toList());
  }

  Future<void> _delete(Member m) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Member', style: TextStyle(fontWeight: FontWeight.w800)),
        content: RichText(
          text: TextSpan(
            style: const TextStyle(color: TaborTheme.textDark, fontSize: 14, height: 1.5),
            children: [
              const TextSpan(text: 'Are you sure you want to permanently delete '),
              TextSpan(text: m.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: TaborTheme.error)),
              const TextSpan(text: '? This cannot be undone.'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: TaborTheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final admin = context.read<AuthProvider>().currentMember!;
    final r = await ApiService.deleteMember(
        adminMobile: admin.mobile, targetMobile: m.mobile);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r['message']?.toString() ?? 'Done'),
        backgroundColor: r['success'] == true ? TaborTheme.success : TaborTheme.error,
      ));
      if (r['success'] == true) _load();
    }
  }

  Future<void> _openAdd() async {
    final result = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => const _MemberFormScreen()));
    if (result == true) _load();
  }

  Future<void> _openEdit(Member m) async {
    final result = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => _MemberFormScreen(editing: m)));
    if (result == true) _load();
  }

  // ── NEW: Admin resets a member's password ──────────────────────────────────
  Future<void> _resetPassword(Member m) async {
    final newPassCtrl = TextEditingController();
    bool obscure = true;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(builder: (ctx, set) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          const Icon(Icons.lock_reset, color: TaborTheme.primary, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Text('Reset Password\n${m.fullName}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
            'Enter a new password for this member. They will use it on their next login.',
            style: TextStyle(fontSize: 12, color: TaborTheme.textMed, height: 1.5),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: newPassCtrl,
            obscureText: obscure,
            decoration: InputDecoration(
              labelText: 'New Password',
              prefixIcon: const Icon(Icons.lock_outline, color: TaborTheme.primary),
              suffixIcon: IconButton(
                icon: Icon(obscure ? Icons.visibility_off : Icons.visibility,
                    color: TaborTheme.textMed, size: 20),
                onPressed: () => set(() => obscure = !obscure),
              ),
            ),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton.icon(
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Reset'),
            onPressed: () async {
              final newPass = newPassCtrl.text.trim();
              if (newPass.isEmpty) return;
              final admin = context.read<AuthProvider>().currentMember!;
              Navigator.pop(ctx);
              final r = await ApiService.resetMemberPassword(
                adminMobile: admin.mobile,
                targetMobile: m.mobile,
                newPassword: newPass,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(r['message']?.toString() ?? 'Done'),
                  backgroundColor:
                      r['success'] == true ? TaborTheme.success : TaborTheme.error,
                ));
              }
            },
          ),
        ],
      )),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _openAdd,
      backgroundColor: TaborTheme.primary,
      icon: const Icon(Icons.person_add, color: Colors.white),
      label: const Text('Add Member', style: TextStyle(color: Colors.white)),
    ),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: TextField(
          controller: _search,
          decoration: const InputDecoration(
            hintText: 'Search members...',
            prefixIcon: Icon(Icons.search, color: TaborTheme.primary),
          ),
        ),
      ),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
            : _filtered.isEmpty
                ? const Center(
                    child: Text('No members found',
                        style: TextStyle(color: TaborTheme.textMed)))
                : RefreshIndicator(
                    onRefresh: _load,
                    color: TaborTheme.primary,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) {
                        final m = _filtered[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: TaborTheme.primary.withOpacity(0.15),
                              child: Text(m.initials,
                                  style: const TextStyle(
                                      color: TaborTheme.primary,
                                      fontWeight: FontWeight.w800)),
                            ),
                            title: Text(m.fullName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 13)),
                            subtitle: Text(m.mobile,
                                style: const TextStyle(
                                    fontSize: 11, color: TaborTheme.textMed)),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              // Edit member
                              IconButton(
                                icon: const Icon(Icons.edit_outlined,
                                    color: TaborTheme.primary, size: 20),
                                tooltip: 'Edit',
                                onPressed: () => _openEdit(m),
                              ),
                              // NEW: Reset password
                              IconButton(
                                icon: const Icon(Icons.lock_reset,
                                    color: Color(0xFF6C63FF), size: 20),
                                tooltip: 'Reset Password',
                                onPressed: () => _resetPassword(m),
                              ),
                              // Delete member
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: TaborTheme.error, size: 20),
                                tooltip: 'Delete',
                                onPressed: () => _delete(m),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
                  ),
      ),
    ]),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// ── Add / Edit Member Form Screen ─────────────────────────────────────────────
// ══════════════════════════════════════════════════════════════════════════════
class _MemberFormScreen extends StatefulWidget {
  final Member? editing;
  const _MemberFormScreen({this.editing});
  @override
  State<_MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends State<_MemberFormScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  String? _errorMsg;

  late final TextEditingController _fname, _sname, _lname;
  late final TextEditingController _mobile, _email;
  late final TextEditingController _birthday, _pob;
  late final TextEditingController _subcity, _kebele, _village;
  late final TextEditingController _churchCourse;
  late final TextEditingController _password;

  String _gender        = 'Male';
  String _maritalStatus = 'Single';
  String _eduLevel      = 'Secondary';
  String _ministry      = 'General';
  String _memberStatus  = 'Active';

  bool get _isEditing => widget.editing != null;

  static const _genders        = ['Male', 'Female'];
  static const _maritalOptions = ['Single', 'Married', 'Widowed', 'Divorced'];
  static const _eduOptions     = ['Primary', 'Secondary', 'Diploma', 'Degree', 'Masters', 'PhD', 'Other'];
  static const _ministries     = [
    'General', 'Praise and Worship', 'Sunday School',
    'Youth Ministry', 'Hostessing', 'Prayer Team', 'Choir'
  ];
  static const _statusOptions  = ['Active', 'Inactive', 'Transferred'];

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _fname        = TextEditingController(text: e?.fname ?? '');
    _sname        = TextEditingController(text: e?.sname ?? '');
    _lname        = TextEditingController(text: e?.lname ?? '');
    _mobile       = TextEditingController(text: e?.mobile ?? '');
    _email        = TextEditingController(text: e?.email ?? '');
    _birthday     = TextEditingController(text: e?.birthday ?? '');
    _pob          = TextEditingController(text: e?.pob ?? '');
    _subcity      = TextEditingController(text: e?.subcity ?? '');
    _kebele       = TextEditingController(text: e?.kebele ?? '');
    _village      = TextEditingController(text: e?.village ?? '');
    _churchCourse = TextEditingController(text: e?.churchCourse ?? '');
    _password     = TextEditingController();
    if (e != null) {
      _gender        = e.gender.isNotEmpty ? e.gender : 'Male';
      _maritalStatus = e.maritalStatus.isNotEmpty ? e.maritalStatus : 'Single';
      _eduLevel      = e.eduLevel.isNotEmpty ? e.eduLevel : 'Secondary';
      _ministry      = e.ministry.isNotEmpty ? e.ministry : 'General';
      _memberStatus  = e.memberStatus.isNotEmpty ? e.memberStatus : 'Active';
    }
  }

  @override
  void dispose() {
    for (final c in [_fname, _sname, _lname, _mobile, _email, _birthday,
        _pob, _subcity, _kebele, _village, _churchCourse, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isEditing && _password.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Please set an initial password for the new member.');
      return;
    }
    setState(() { _saving = true; _errorMsg = null; });
    final admin = context.read<AuthProvider>().currentMember!;
    final data = {
      'admin_mobile':  admin.mobile,
      'fname':         _fname.text.trim(),
      'sname':         _sname.text.trim(),
      'lname':         _lname.text.trim(),
      'mobile':        _mobile.text.trim(),
      'email':         _email.text.trim(),
      'Gender':        _gender,
      'Birthday':      _birthday.text.trim(),
      'pob':           _pob.text.trim(),
      'Subcity':       _subcity.text.trim(),
      'Kebele':        _kebele.text.trim(),
      'Village':       _village.text.trim(),
      'Meritalstutes': _maritalStatus,
      'Edulevel':      _eduLevel,
      'ministry':      _ministry,
      'Churchcourse':  _churchCourse.text.trim(),
      'Memberstatus':  _memberStatus,
      if (!_isEditing) 'password': _password.text.trim(),
      if (_isEditing)  'target_mobile': widget.editing!.mobile,
    };
    final Map<String, dynamic> result = _isEditing
        ? await ApiService.editMember(data)
        : await ApiService.addMember(data);
    if (mounted) {
      setState(() => _saving = false);
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message']?.toString() ??
              (_isEditing ? 'Member updated.' : 'Member added successfully.')),
          backgroundColor: TaborTheme.success,
        ));
        Navigator.pop(context, true);
      } else {
        setState(() => _errorMsg =
            result['message']?.toString() ?? 'Something went wrong. Please try again.');
      }
    }
  }

  Widget _field(String label, TextEditingController ctrl,
      {TextInputType? keyboard, bool required = false, bool obscure = false,
       String? hint, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl, obscureText: obscure,
        maxLines: maxLines, keyboardType: keyboard,
        decoration: InputDecoration(labelText: label, hintText: hint),
        validator: required
            ? (v) => (v == null || v.trim().isEmpty) ? '$label is required' : null
            : null,
      ),
    );
  }

  Widget _dropdown<T>(String label, T value, List<T> items, void Function(T?) onChanged) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DropdownButtonFormField<T>(
          value: value,
          decoration: InputDecoration(labelText: label),
          items: items.map((v) => DropdownMenuItem(value: v, child: Text(v.toString()))).toList(),
          onChanged: onChanged,
        ),
      );

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 10),
    child: Row(children: [
      Container(width: 4, height: 18, decoration: BoxDecoration(
          color: TaborTheme.primary, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(title, style: const TextStyle(
          fontWeight: FontWeight.w800, fontSize: 14, color: TaborTheme.textDark)),
    ]),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_isEditing ? 'Edit Member' : 'Add New Member'),
      actions: [
        TextButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('SAVE', style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
        ),
      ],
    ),
    body: Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (_errorMsg != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                  color: TaborTheme.error.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: TaborTheme.error.withOpacity(0.3))),
              child: Row(children: [
                const Icon(Icons.error_outline, color: TaborTheme.error, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(_errorMsg!,
                    style: const TextStyle(
                        color: TaborTheme.error, fontSize: 13, fontWeight: FontWeight.w600))),
              ]),
            ),
          ],
          _section('Personal Information'),
          _field('First Name', _fname, required: true),
          _field('Middle Name', _sname),
          _field('Last Name', _lname, required: true),
          _dropdown('Gender', _gender, _genders, (v) => setState(() => _gender = v!)),
          _field('Birthday', _birthday, hint: 'YYYY-MM-DD', keyboard: TextInputType.datetime),
          _field('Place of Birth', _pob),
          _dropdown('Marital Status', _maritalStatus, _maritalOptions,
              (v) => setState(() => _maritalStatus = v!)),
          _section('Contact'),
          _field('Phone Number', _mobile, required: true, keyboard: TextInputType.phone),
          _field('Email', _email, keyboard: TextInputType.emailAddress),
          _section('Address'),
          _field('Subcity', _subcity),
          _field('Kebele', _kebele),
          _field('Village / Area', _village),
          _section('Church Information'),
          _dropdown('Ministry', _ministry, _ministries,
              (v) => setState(() => _ministry = v!)),
          _dropdown('Education Level', _eduLevel, _eduOptions,
              (v) => setState(() => _eduLevel = v!)),
          _field('Church Course', _churchCourse),
          _dropdown('Member Status', _memberStatus, _statusOptions,
              (v) => setState(() => _memberStatus = v!)),
          if (!_isEditing) ...[
            _section('Login Credentials'),
            _field('Initial Password', _password, required: true, obscure: true,
                hint: 'Member will use this to log in'),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Icon(_isEditing ? Icons.save_rounded : Icons.person_add_rounded),
              label: Text(_saving ? 'Saving...' : (_isEditing ? 'Save Changes' : 'Add Member')),
            ),
          ),
          const SizedBox(height: 30),
        ]),
      ),
    ),
  );
}

// ── Role Badge widget ─────────────────────────────────────────────────────────
class _RoleBadge extends StatelessWidget {
  final AppRole role;
  const _RoleBadge(this.role);

  Color _color() {
    switch (role) {
      case AppRole.admin:     return TaborTheme.primary;
      case AppRole.finance:   return TaborTheme.success;
      case AppRole.secretary: return const Color(0xFF6C63FF);
      case AppRole.reverend:  return TaborTheme.accent;
      default:                return TaborTheme.textLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _color();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
      child: Text(role.label,
          style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Admin: Family Groups Tab — FIXED: search + single-select picker
// ══════════════════════════════════════════════════════════════════════════════
class AdminFamilyGroupsTab extends StatefulWidget {
  const AdminFamilyGroupsTab({super.key});
  @override
  State<AdminFamilyGroupsTab> createState() => _AdminFamilyGroupsTabState();
}

class _AdminFamilyGroupsTabState extends State<AdminFamilyGroupsTab> {
  List<FamilyGroup> _groups = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final g = await ApiService.getFamilyGroups(mobile: mobile, viewAll: true);
    if (mounted) setState(() { _groups = g; _loading = false; });
  }

  Future<void> _createGroup() async {
    final nameCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Create Family Group'),
        content: TextField(controller: nameCtrl,
            decoration: const InputDecoration(
                labelText: 'Group Name (e.g. Abebe\'s Family)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final mobile = context.read<AuthProvider>().currentMember!.mobile;
              Navigator.pop(context);
              final r = await ApiService.createFamilyGroup(
                  name: nameCtrl.text.trim(), createdBy: mobile);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(r['message']?.toString() ?? 'Done'),
                  backgroundColor: r['success'] == true ? TaborTheme.success : TaborTheme.error,
                ));
                if (r['success'] == true) _load();
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteGroup(FamilyGroup g) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Family Group'),
        content: Text('Delete "${g.name}"? This will remove all members and chats.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: TaborTheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final r = await ApiService.deleteFamilyGroup(groupId: g.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r['message']?.toString() ?? 'Done'),
        backgroundColor: r['success'] == true ? TaborTheme.success : TaborTheme.error,
      ));
      if (r['success'] == true) _load();
    }
  }

  // ── FIXED: search picker → then relationship dialog ────────────────────────
  Future<void> _addMember(FamilyGroup g) async {
    final allMembers = await ApiService.getMembers();
    final existing = g.members.map((m) => m.mobile).toSet();
    final available = allMembers.where((m) => !existing.contains(m.mobile)).toList();

    if (!mounted) return;

    // Step 1: pick the member with the searchable picker (single-select)
    final picked = await showMemberPickerDialog(
      context: context,
      available: available,
      title: 'Add Member to ${g.name}',
      multiSelect: false,
    );
    if (picked == null || picked.isEmpty || !mounted) return;

    final member = picked.first;

    // Step 2: pick the relationship
    String rel = 'Husband';
    final relPicked = await showDialog<String>(
      context: context,
      builder: (_) => StatefulBuilder(builder: (ctx, set) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Relationship for ${member.fullName}'),
        content: DropdownButtonFormField<String>(
          value: rel,
          decoration: const InputDecoration(labelText: 'Relationship'),
          items: ['Husband','Wife','Son','Daughter','Father','Mother','Relative','Other']
              .map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
          onChanged: (v) => set(() => rel = v!),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, rel),
              child: const Text('Confirm')),
        ],
      )),
    );
    if (relPicked == null || !mounted) return;

    final r = await ApiService.addFamilyGroupMember(
        groupId: g.id, mobile: member.mobile, relationship: relPicked);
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
      onPressed: _createGroup,
      backgroundColor: TaborTheme.primary,
      icon: const Icon(Icons.add, color: Colors.white),
      label: const Text('New Family Group', style: TextStyle(color: Colors.white)),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
        : RefreshIndicator(
            onRefresh: _load,
            color: TaborTheme.primary,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
              itemCount: _groups.length,
              itemBuilder: (_, i) {
                final g = _groups[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: ExpansionTile(
                    leading: const Icon(Icons.family_restroom, color: TaborTheme.primary),
                    title: Text(g.name,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text('${g.members.length} members',
                        style: const TextStyle(fontSize: 11, color: TaborTheme.textMed)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                          icon: const Icon(Icons.person_add_outlined,
                              color: TaborTheme.primary, size: 20),
                          tooltip: 'Add member',
                          onPressed: () => _addMember(g)),
                      IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: TaborTheme.error, size: 20),
                          tooltip: 'Delete group',
                          onPressed: () => _deleteGroup(g)),
                    ]),
                    children: g.members.map((m) => ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: TaborTheme.primary.withOpacity(0.12),
                        child: Text(
                          m.fullName.isNotEmpty ? m.fullName[0].toUpperCase() : '?',
                          style: const TextStyle(
                              color: TaborTheme.primary, fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                      title: Text(m.fullName,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      subtitle: Text(m.relationship,
                          style: const TextStyle(fontSize: 11, color: TaborTheme.primary)),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline,
                            color: TaborTheme.error, size: 18),
                        onPressed: () async {
                          final r = await ApiService.removeFamilyGroupMember(
                              groupId: g.id, mobile: m.mobile);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(r['message']?.toString() ?? 'Done'),
                              backgroundColor: r['success'] == true
                                  ? TaborTheme.success : TaborTheme.error,
                            ));
                            if (r['success'] == true) _load();
                          }
                        },
                      ),
                    )).toList(),
                  ),
                );
              },
            ),
          ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// Admin: Group Categories + Subgroups Tab
// (search+multi-select for _addMemberToSubgroup, all edit/delete/confirm kept)
// ══════════════════════════════════════════════════════════════════════════════
class AdminCategoriesTab extends StatefulWidget {
  const AdminCategoriesTab({super.key});
  @override
  State<AdminCategoriesTab> createState() => _AdminCategoriesTabState();
}

class _AdminCategoriesTabState extends State<AdminCategoriesTab> {
  List<GroupCategory> _cats = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final c = await ApiService.getGroupCategories(mobile: mobile, viewAll: true);
    if (mounted) setState(() { _cats = c; _loading = false; });
  }

  String get _adminMobile =>
      context.read<AuthProvider>().currentMember!.mobile;

  void _snack(Map r) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(r['message']?.toString() ?? 'Done'),
      backgroundColor: r['success'] == true ? TaborTheme.success : TaborTheme.error,
    ));
  }

  Future<void> _createCategory() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Create Category'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Category Name')),
          const SizedBox(height: 12),
          TextField(controller: descCtrl, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description (optional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final r = await ApiService.createGroupCategory(
                  name: nameCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  createdBy: _adminMobile);
              _snack(r);
              if (r['success'] == true) _load();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _editCategory(GroupCategory cat) async {
    final nameCtrl = TextEditingController(text: cat.name);
    final descCtrl = TextEditingController(text: cat.description);
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Category'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Category Name')),
          const SizedBox(height: 12),
          TextField(controller: descCtrl, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description (optional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final r = await ApiService.editGroupCategory(
                  id: cat.id,
                  name: nameCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  mobile: _adminMobile);
              _snack(r);
              if (r['success'] == true) _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCategory(GroupCategory cat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text('Delete "${cat.name}" and all its subgroups? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: TaborTheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final r = await ApiService.deleteGroupCategory(cat.id, mobile: _adminMobile);
    _snack(r);
    if (r['success'] == true) _load();
  }

  Future<void> _createSubgroup(GroupCategory cat) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Add Subgroup to ${cat.name}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Subgroup Name')),
          const SizedBox(height: 12),
          TextField(controller: descCtrl, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description (optional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final r = await ApiService.createSubgroup(
                  categoryId: cat.id,
                  name: nameCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  createdBy: _adminMobile);
              _snack(r);
              if (r['success'] == true) _load();
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _editSubgroup(Subgroup sub) async {
    final nameCtrl = TextEditingController(text: sub.name);
    final descCtrl = TextEditingController(text: sub.description);
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Subgroup'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Subgroup Name')),
          const SizedBox(height: 12),
          TextField(controller: descCtrl, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description (optional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final r = await ApiService.editSubgroup(
                  id: sub.id,
                  name: nameCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  mobile: _adminMobile);
              _snack(r);
              if (r['success'] == true) _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSubgroup(Subgroup sub) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Subgroup'),
        content: Text('Delete "${sub.name}"? All members will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: TaborTheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final r = await ApiService.deleteSubgroup(sub.id, mobile: _adminMobile);
    _snack(r);
    if (r['success'] == true) _load();
  }

  // ── UPDATED: search + multi-select picker ─────────────────────────────────
  Future<void> _addMemberToSubgroup(Subgroup sub) async {
    final allMembers = await ApiService.getMembers();
    final existing = sub.memberMobiles.toSet();
    final available = allMembers.where((m) => !existing.contains(m.mobile)).toList();
    if (!mounted) return;

    final picked = await showMemberPickerDialog(
      context: context,
      available: available,
      title: 'Add Members to ${sub.name}',
      multiSelect: true,
    );
    if (picked == null || picked.isEmpty || !mounted) return;

    int successCount = 0;
    for (final m in picked) {
      final r = await ApiService.addSubgroupMember(
          subgroupId: sub.id,
          mobile: m.mobile,
          createdBy: _adminMobile);
      if (r['success'] == true) successCount++;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(successCount == picked.length
            ? 'Added $successCount member${successCount == 1 ? '' : 's'} successfully'
            : '$successCount of ${picked.length} members added'),
        backgroundColor: successCount > 0 ? TaborTheme.success : TaborTheme.error,
      ));
      if (successCount > 0) _load();
    }
  }

  Future<void> _removeMember(Subgroup sub, SubgroupMember m) async {
    final r = await ApiService.removeSubgroupMember(
        subgroupId: sub.id, mobile: m.mobile, createdBy: _adminMobile);
    _snack(r);
    if (r['success'] == true) _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _createCategory,
      backgroundColor: TaborTheme.primary,
      icon: const Icon(Icons.add, color: Colors.white),
      label: const Text('New Category', style: TextStyle(color: Colors.white)),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
        : RefreshIndicator(
            onRefresh: _load,
            color: TaborTheme.primary,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
              itemCount: _cats.length,
              itemBuilder: (_, i) {
                final cat = _cats[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: ExpansionTile(
                    leading: const Icon(Icons.category, color: TaborTheme.primary),
                    title: Text(cat.name,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text('${cat.subgroups.length} subgroups',
                        style: const TextStyle(fontSize: 11, color: TaborTheme.textMed)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                          icon: const Icon(Icons.edit_outlined,
                              color: TaborTheme.primary, size: 20),
                          tooltip: 'Edit category',
                          onPressed: () => _editCategory(cat)),
                      IconButton(
                          icon: const Icon(Icons.add_circle_outline,
                              color: TaborTheme.primary, size: 20),
                          tooltip: 'Add subgroup',
                          onPressed: () => _createSubgroup(cat)),
                      IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: TaborTheme.error, size: 20),
                          tooltip: 'Delete category',
                          onPressed: () => _deleteCategory(cat)),
                    ]),
                    children: cat.subgroups.map((sub) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.group,
                              color: TaborTheme.primary, size: 20),
                          title: Text(sub.name,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              sub.description.isNotEmpty
                                  ? sub.description
                                  : '${sub.memberMobiles.length} members',
                              style: const TextStyle(fontSize: 11)),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                                icon: const Icon(Icons.person_add_outlined,
                                    color: TaborTheme.primary, size: 18),
                                tooltip: 'Add members',
                                onPressed: () => _addMemberToSubgroup(sub)),
                            IconButton(
                                icon: const Icon(Icons.edit_outlined,
                                    color: TaborTheme.primary, size: 18),
                                tooltip: 'Edit subgroup',
                                onPressed: () => _editSubgroup(sub)),
                            IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: TaborTheme.error, size: 18),
                                tooltip: 'Delete subgroup',
                                onPressed: () => _deleteSubgroup(sub)),
                          ]),
                        ),
                        ...sub.members.map((m) => Padding(
                          padding: const EdgeInsets.only(left: 56, right: 8, bottom: 4),
                          child: Row(children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: TaborTheme.primary.withOpacity(0.12),
                              child: Text(
                                m.fullName.isNotEmpty ? m.fullName[0].toUpperCase() : '?',
                                style: const TextStyle(
                                    color: TaborTheme.primary,
                                    fontWeight: FontWeight.w800, fontSize: 11),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(m.fullName,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline,
                                  color: TaborTheme.error, size: 16),
                              tooltip: 'Remove member',
                              onPressed: () => _removeMember(sub, m),
                            ),
                          ]),
                        )),
                        const Divider(height: 1),
                      ],
                    )).toList(),
                  ),
                );
              },
            ),
          ),
  );
}