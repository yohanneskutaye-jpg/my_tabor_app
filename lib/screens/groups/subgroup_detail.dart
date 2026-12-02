// ============================================================
// subgroup_detail.dart — Subgroup with Members + Chat
// Admin: add/remove members. All members in group: chat.
// ============================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';

class SubgroupDetail extends StatefulWidget {
  final Subgroup subgroup;
  final Color color;
  const SubgroupDetail({super.key, required this.subgroup, required this.color});
  @override
  State<SubgroupDetail> createState() => _SubgroupDetailState();
}

class _SubgroupDetailState extends State<SubgroupDetail>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  late Subgroup _subgroup;

  @override
  void initState() {
    super.initState();
    _subgroup = widget.subgroup;
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> _refresh() async {
    final updated = await ApiService.getSubgroupDetail(_subgroup.id);
    if (mounted && updated != null) setState(() => _subgroup = updated);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_subgroup.name),
      bottom: TabBar(
        controller: _tab,
        indicatorColor: TaborTheme.accent,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white54,
        tabs: [
          Tab(icon: const Icon(Icons.people, size: 16),
              text: 'Members (${_subgroup.members.length})'),
          const Tab(icon: Icon(Icons.chat, size: 16), text: 'Chat'),
        ],
      ),
    ),
    body: TabBarView(controller: _tab, children: [
      _MembersTab(subgroup: _subgroup, color: widget.color,
          onRefresh: _refresh),
      _ChatTab(subgroup: _subgroup),
    ]),
  );
}

// ── Members Tab ───────────────────────────────────────────────────────────────
class _MembersTab extends StatelessWidget {
  final Subgroup subgroup;
  final Color color;
  final VoidCallback onRefresh;
  const _MembersTab({
    required this.subgroup, required this.color, required this.onRefresh});

  Future<void> _addMember(BuildContext context) async {
    final allMembers = await ApiService.getAllMembers();
    if (!context.mounted) return;

    final myMobile = context.read<AuthProvider>().currentMember?.mobile ?? '';
    final existing = subgroup.memberMobiles.toSet();
    final available = allMembers
        .where((m) => !existing.contains(m.mobile))
        .toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All members already added')));
      return;
    }

    String search = '';
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final filtered = available
              .where((m) =>
                  m.fullName.toLowerCase().contains(search.toLowerCase()) ||
                  m.mobile.contains(search))
              .toList();
          return AlertDialog(
            title: Text('Add to ${subgroup.name}'),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search name or phone...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                  ),
                  onChanged: (v) => set(() => search = v),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(child: Text('No members found'))
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final m = filtered[i];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    TaborTheme.primary.withOpacity(0.12),
                                child: Text(m.initials,
                                    style: const TextStyle(
                                        color: TaborTheme.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12)),
                              ),
                              title: Text(m.fullName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13)),
                              subtitle: Text(m.mobile,
                                  style: const TextStyle(fontSize: 11)),
                              onTap: () async {
                                Navigator.pop(ctx);
                                final result =
                                    await ApiService.addSubgroupMember(
                                  subgroupId: subgroup.id,
                                  mobile: m.mobile,          // ← FIXED
                                  createdBy: myMobile,       // ← FIXED
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(
                                    content: Text(result['success'] == true
                                        ? '${m.fullName} added!'
                                        : result['message'] ?? 'Failed'),
                                    backgroundColor:
                                        result['success'] == true
                                            ? TaborTheme.success
                                            : TaborTheme.error,
                                  ));
                                  if (result['success'] == true) onRefresh();
                                }
                              },
                            );
                          },
                        ),
                ),
              ]),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close')),
            ],
          );
        },
      ),
    );
  }

  Future<void> _removeMember(BuildContext context, SubgroupMember m) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text('Remove ${m.fullName} from this group?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove',
                style: TextStyle(color: TaborTheme.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final myMobile = context.read<AuthProvider>().currentMember?.mobile ?? '';
    final result = await ApiService.removeSubgroupMember(
        subgroupId: subgroup.id,
        mobile: m.mobile,        // ← FIXED
        createdBy: myMobile);    // ← FIXED
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result['success'] == true
            ? 'Member removed' : result['message'] ?? 'Failed'),
        backgroundColor: result['success'] == true
            ? TaborTheme.success : TaborTheme.error,
      ));
      if (result['success'] == true) onRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;

    return Scaffold(
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _addMember(context),
              backgroundColor: TaborTheme.primary,
              icon: const Icon(Icons.person_add, color: Colors.white),
              label: const Text('Add Member',
                  style: TextStyle(color: Colors.white)),
            )
          : null,
      body: subgroup.members.isEmpty
          ? Center(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                const Icon(Icons.people_outline,
                    size: 64, color: TaborTheme.textLight),
                const SizedBox(height: 16),
                const Text('No members yet',
                    style: TextStyle(color: TaborTheme.textMed)),
                if (isAdmin) ...[
                  const SizedBox(height: 8),
                  const Text('Tap + to add members',
                      style: TextStyle(
                          color: TaborTheme.textLight, fontSize: 12)),
                ],
              ]))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              itemCount: subgroup.members.length,
              itemBuilder: (_, i) {
                final m = subgroup.members[i];
                final parts = m.fullName.split(' ');
                final initials = parts.length >= 2
                    ? '${parts[0][0]}${parts.last[0]}'.toUpperCase()
                    : m.fullName.isNotEmpty
                        ? m.fullName[0].toUpperCase()
                        : '?';
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withOpacity(0.15),
                      child: Text(initials,
                          style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w800)),
                    ),
                    title: Row(children: [
                      Expanded(
                        child: Text(m.fullName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13)),
                      ),
                      if (m.isLeader)                 // ← NOW WORKS
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                              color: TaborTheme.accent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6)),
                          child: const Text('Leader',
                              style: TextStyle(
                                  fontSize: 9,
                                  color: TaborTheme.accent,
                                  fontWeight: FontWeight.w700)),
                        ),
                    ]),
                    subtitle: Text(m.mobile,
                        style: const TextStyle(
                            fontSize: 11, color: TaborTheme.textMed)),
                    trailing: isAdmin
                        ? IconButton(
                            icon: const Icon(Icons.remove_circle_outline,
                                color: TaborTheme.error),
                            onPressed: () => _removeMember(context, m),
                          )
                        : null,
                  ),
                );
              },
            ),
    );
  }
}

// ── Chat Tab ──────────────────────────────────────────────────────────────────
class _ChatTab extends StatefulWidget {
  final Subgroup subgroup;
  const _ChatTab({required this.subgroup});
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
    final msgs = await ApiService.getSubgroupChat(
        subgroupId: widget.subgroup.id);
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
    final mobile =
        context.read<AuthProvider>().currentMember!.mobile;
    setState(() => _sending = true);
    _ctrl.clear();
    await ApiService.sendSubgroupChat(
        subgroupId: widget.subgroup.id,
        senderMobile: mobile,
        message: text);
    if (mounted) {
      setState(() => _sending = false);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final myMobile =
        context.read<AuthProvider>().currentMember!.mobile;

    return Column(children: [
      Expanded(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                    color: TaborTheme.primary))
            : _messages.isEmpty
                ? const Center(
                    child: Text('No messages yet. Say hello!',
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
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width *
                                  0.72),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isMe
                                ? TaborTheme.primary
                                : Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft:
                                  Radius.circular(isMe ? 16 : 4),
                              bottomRight:
                                  Radius.circular(isMe ? 4 : 16),
                            ),
                            boxShadow: [
                              BoxShadow(
                                  color:
                                      Colors.black.withOpacity(0.06),
                                  blurRadius: 6)
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: isMe
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              if (!isMe)
                                Text(m.senderName,
                                    style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: TaborTheme.primary)),
                              Text(m.message,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: isMe
                                          ? Colors.white
                                          : TaborTheme.textDark)),
                              const SizedBox(height: 2),
                              Text(
                                m.sentAt.length > 16
                                    ? m.sentAt.substring(11, 16)
                                    : m.sentAt,
                                style: TextStyle(
                                    fontSize: 9,
                                    color: isMe
                                        ? Colors.white54
                                        : TaborTheme.textLight),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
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
                      borderSide:
                          BorderSide(color: Colors.grey.shade200)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide:
                          BorderSide(color: Colors.grey.shade200)),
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
                width: 44,
                height: 44,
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
                    : const Icon(Icons.send,
                        color: Colors.white, size: 20),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }
}