// ============================================================
// family_group_detail.dart — Family Group with Chat & Schedule
// Leader can add/edit/delete schedule. All members can chat.
// ============================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';

class FamilyGroupDetail extends StatefulWidget {
  final FamilyGroup group;
  const FamilyGroupDetail({super.key, required this.group});
  @override
  State<FamilyGroupDetail> createState() => _FamilyGroupDetailState();
}

class _FamilyGroupDetailState extends State<FamilyGroupDetail>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  late FamilyGroup _group;

  @override
  void initState() {
    super.initState();
    _group = widget.group;
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_group.name),
      bottom: TabBar(
        controller: _tab,
        indicatorColor: TaborTheme.accent,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white54,
        tabs: const [
          Tab(icon: Icon(Icons.people, size: 16), text: 'Members'),
          Tab(icon: Icon(Icons.chat, size: 16), text: 'Chat'),
          Tab(icon: Icon(Icons.calendar_month, size: 16), text: 'Schedule'),
        ],
      ),
    ),
    body: TabBarView(controller: _tab, children: [
      _MembersTab(group: _group),
      _ChatTab(group: _group),
      _ScheduleTab(group: _group),
    ]),
  );
}

// ── Members Tab ───────────────────────────────────────────────────────────────
class _MembersTab extends StatelessWidget {
  final FamilyGroup group;
  const _MembersTab({required this.group});

  static const _relColors = {
    'Husband': Color(0xFF1E2A6E), 'Wife': Color(0xFFFF2D87),
    'Son': Color(0xFF2DB67A),    'Daughter': Color(0xFF6C63FF),
    'Father': Color(0xFFFF9500), 'Mother': Color(0xFFFF6B6B),
    'Relative': Color(0xFF9EA3BF), 'Other': Color(0xFF4A4F6A),
    'Member': Color(0xFF2DB67A), 'Leader': TaborTheme.accent,
  };

  @override
  Widget build(BuildContext context) {
    final members = group.members;
    if (members.isEmpty) {
      return const Center(child: Text('No members in this group',
          style: TextStyle(color: TaborTheme.textMed)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: members.length,
      itemBuilder: (_, i) {
        final m = members[i];
        final c = _relColors[m.relationship] ?? TaborTheme.primary;
        final parts = m.fullName.split(' ');
        final initials = parts.length >= 2
            ? '${parts[0][0]}${parts.last[0]}'.toUpperCase()
            : m.fullName.isNotEmpty ? m.fullName[0].toUpperCase() : '?';
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: c.withOpacity(0.15),
              child: Text(initials,
                  style: TextStyle(color: c, fontWeight: FontWeight.w800)),
            ),
            title: Row(children: [
              Text(m.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              if (m.groupRole == 'leader') ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: TaborTheme.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Leader',
                      style: TextStyle(
                          fontSize: 9, color: TaborTheme.accent,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ]),
            subtitle: Text(m.mobile,
                style: const TextStyle(fontSize: 11, color: TaborTheme.textMed)),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: c.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(m.relationship,
                  style: TextStyle(color: c, fontSize: 10,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        );
      },
    );
  }
}

// ── Chat Tab ──────────────────────────────────────────────────────────────────
class _ChatTab extends StatefulWidget {
  final FamilyGroup group;
  const _ChatTab({required this.group});
  @override
  State<_ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<_ChatTab> {
  List<ChatMessage> _messages = [];
  bool _loading = true;
  bool _sending = false;
  final _ctrl   = TextEditingController();
  final _scroll = ScrollController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final msgs = await ApiService.getFamilyChat(groupId: widget.group.id);
    if (mounted) {
      setState(() { _messages = msgs; _loading = false; });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients && _scroll.position.hasContentDimensions) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut);
        }
      });
    }
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    setState(() => _sending = true);
    _ctrl.clear();
    final result = await ApiService.sendFamilyChat(
        groupId: widget.group.id, senderMobile: mobile, message: text);
    if (mounted) {
      setState(() => _sending = false);
      if (result['success'] == true) {
        _load();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message'] ?? 'Failed to send'),
          backgroundColor: TaborTheme.error,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myMobile = context.read<AuthProvider>().currentMember!.mobile;

    return Column(children: [
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
            : _messages.isEmpty
                ? const Center(child: Text('No messages yet. Say hello!',
                    style: TextStyle(color: TaborTheme.textMed)))
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = _messages[i];
                      final isMe = m.senderMobile == myMobile;
                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.72),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isMe ? TaborTheme.primary : Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(isMe ? 16 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 16),
                            ),
                            boxShadow: [BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 6)],
                          ),
                          child: Column(
                            crossAxisAlignment: isMe
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              if (!isMe) Text(m.senderName,
                                  style: const TextStyle(
                                      fontSize: 10, fontWeight: FontWeight.w700,
                                      color: TaborTheme.primary)),
                              Text(m.message,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: isMe ? Colors.white : TaborTheme.textDark)),
                              const SizedBox(height: 2),
                              Text(
                                m.sentAt.length > 16
                                    ? m.sentAt.substring(11, 16) : m.sentAt,
                                style: TextStyle(
                                    fontSize: 9,
                                    color: isMe ? Colors.white54 : TaborTheme.textLight),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
      // Input bar
      Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
        child: SafeArea(
          top: false,
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(color: Colors.grey.shade200)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(color: Colors.grey.shade200)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(
                          color: TaborTheme.primary, width: 1.5)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _sending ? null : _send,
              child: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                    color: _sending
                        ? TaborTheme.primary.withOpacity(0.5)
                        : TaborTheme.primary,
                    shape: BoxShape.circle),
                child: _sending
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }
}

// ── Schedule Tab ──────────────────────────────────────────────────────────────
class _ScheduleTab extends StatefulWidget {
  final FamilyGroup group;
  const _ScheduleTab({required this.group});
  @override
  State<_ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<_ScheduleTab> {
  List<FamilySchedule> _schedules = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final s = await ApiService.getFamilySchedules(groupId: widget.group.id);
    if (mounted) setState(() { _schedules = s; _loading = false; });
  }

  // Check if current user can manage schedule
  bool _canManageSchedule(BuildContext context) {
    final auth = context.read<AuthProvider>();
    if (auth.isAdmin || auth.isReverend || auth.isElder) return true;
    final mobile = auth.currentMember!.mobile;
    // Check if leader in this group
    final member = widget.group.members
        .where((m) => m.mobile == mobile)
        .firstOrNull;
    return member?.groupRole == 'leader';
  }

  static const _typeColors = {
    'Bible Study': Color(0xFF1E2A6E),
    'Family Worship': TaborTheme.accent,
    'Prayer Time': Color(0xFF2DB67A),
    'Devotion Time': Color(0xFF6C63FF),
    'Praise Time': Color(0xFFFF2D87),
    'Special Event': Color(0xFFFF9500),
  };

  static const _typeIcons = {
    'Bible Study': Icons.menu_book,
    'Family Worship': Icons.church,
    'Prayer Time': Icons.volunteer_activism,
    'Devotion Time': Icons.self_improvement,
    'Praise Time': Icons.music_note,
    'Special Event': Icons.celebration,
  };

  Future<void> _addSchedule(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String type = 'Bible Study';
    String freq = 'weekly';
    DateTime picked = DateTime.now();

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Schedule'),
        content: SingleChildScrollView(child: StatefulBuilder(
          builder: (ctx, set) => Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Title')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: _typeColors.keys
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => set(() => type = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: freq,
              decoration: const InputDecoration(labelText: 'Frequency'),
              items: ['daily', 'weekly', 'monthly', 'once']
                  .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                  .toList(),
              onChanged: (v) => set(() => freq = v!),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today, color: TaborTheme.primary),
              title: Text(
                '${picked.year}-${picked.month.toString().padLeft(2,'0')}-'
                '${picked.day.toString().padLeft(2,'0')} '
                '${picked.hour.toString().padLeft(2,'0')}:${picked.minute.toString().padLeft(2,'0')}'),
              onTap: () async {
                final d = await showDatePicker(
                    context: ctx,
                    initialDate: picked,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)));
                if (d != null) set(() => picked = d);
              },
            ),
            TextField(controller: notesCtrl, maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notes (optional)')),
          ]),
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final scheduledAt =
                  '${picked.year}-${picked.month.toString().padLeft(2,'0')}-'
                  '${picked.day.toString().padLeft(2,'0')} '
                  '${picked.hour.toString().padLeft(2,'0')}:'
                  '${picked.minute.toString().padLeft(2,'0')}:00';
              final r = await ApiService.addFamilySchedule(
                groupId: widget.group.id,
                title: titleCtrl.text.trim(),
                type: type, frequency: freq,
                scheduledAt: scheduledAt,
                notes: notesCtrl.text.trim(),
                createdBy: auth.currentMember!.mobile,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(r['message']?.toString() ?? 'Done'),
                  backgroundColor: r['success'] == true
                      ? TaborTheme.success : TaborTheme.error,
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

  @override
  Widget build(BuildContext context) {
    final canManage = _canManageSchedule(context);

    return Scaffold(
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _addSchedule(context),
              backgroundColor: TaborTheme.primary,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Add', style: TextStyle(color: Colors.white)),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
          : _schedules.isEmpty
              ? Center(child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calendar_today,
                        size: 64, color: TaborTheme.textLight),
                    const SizedBox(height: 16),
                    const Text('No schedules yet',
                        style: TextStyle(color: TaborTheme.textMed)),
                    if (!canManage) const SizedBox(height: 8),
                    if (!canManage) const Text(
                        'Only the group leader can add schedules',
                        style: TextStyle(
                            fontSize: 12, color: TaborTheme.textLight)),
                  ],
                ))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: TaborTheme.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                    itemCount: _schedules.length,
                    itemBuilder: (_, i) {
                      final s = _schedules[i];
                      final c = _typeColors[s.type] ?? TaborTheme.primary;
                      final ic = _typeIcons[s.type] ?? Icons.event;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          leading: Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                                color: c.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12)),
                            child: Icon(ic, color: c, size: 22),
                          ),
                          title: Text(s.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13)),
                          subtitle: Text(
                              '${s.type} · ${s.frequency} · '
                              '${s.scheduledAt.length > 16 ? s.scheduledAt.substring(0, 16) : s.scheduledAt}',
                              style: const TextStyle(
                                  fontSize: 11, color: TaborTheme.textMed)),
                          trailing: canManage
                              ? IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: TaborTheme.error),
                                  onPressed: () async {
                                    final mobile = context
                                        .read<AuthProvider>()
                                        .currentMember!
                                        .mobile;
                                    final r = await ApiService.deleteFamilySchedule(
                                        s.id, mobile: mobile,
                                        groupId: widget.group.id);
                                    if (mounted && r['success'] == true) _load();
                                  })
                              : null,
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
