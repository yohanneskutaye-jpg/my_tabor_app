// ============================================================
// members_screen.dart — Members Directory
// Regular members: see Reverend list (name + contact) only.
// Admin / Finance / Secretary / Reverend: see full directory.
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});
  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  List<Member> _all = [], _filtered = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();
  String _selectedMinistry = 'All';

  final _ministries = [
    'All', 'Praise and Worship', 'Sunday School',
    'Youth Ministry', 'Hostessing', 'Prayer Team', 'Choir'
  ];

  // Whether the current user is a plain member (restricted view).
  bool get _isMemberOnly {
    final auth = context.read<AuthProvider>();
    return auth.isMember;
  }

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_filter);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    if (_isMemberOnly) {
      // Regular members: fetch all members but keep only reverends.
      final all = await ApiService.getMembers();
      final reverends = all.where((m) => m.role.isReverend).toList();
      if (mounted) {
        setState(() {
          _all = reverends;
          _filtered = reverends;
          _loading = false;
        });
      }
    } else {
      // Privileged roles: full directory.
      final m = await ApiService.getMembers();
      if (mounted) setState(() { _all = m; _filtered = m; _loading = false; });
    }
  }

  void _filter() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtered = _all.where((m) {
        final ms = _isMemberOnly ||
            _selectedMinistry == 'All' ||
            m.ministry == _selectedMinistry;
        final qs = m.fullName.toLowerCase().contains(q) ||
            m.mobile.contains(q) ||
            (!_isMemberOnly && m.ministry.toLowerCase().contains(q));
        return ms && qs;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final memberOnly = _isMemberOnly;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          memberOnly
              ? 'Reverends (${_filtered.length})'
              : 'Members (${_filtered.length})',
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load)
        ],
      ),
      body: Column(children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: memberOnly
                  ? 'Search by name or phone...'
                  : 'Search by name, phone, ministry...',
              prefixIcon: const Icon(Icons.search, color: TaborTheme.primary),
            ),
          ),
        ),

        // Ministry filter chips — only shown to privileged roles
        if (!memberOnly) ...[
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _ministries.length,
              itemBuilder: (_, i) {
                final m = _ministries[i];
                final active = m == _selectedMinistry;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedMinistry = m);
                    _filter();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? TaborTheme.primary : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: active
                              ? TaborTheme.primary
                              : Colors.grey.shade200),
                    ),
                    child: Text(m,
                        style: TextStyle(
                            color: active ? Colors.white : TaborTheme.textMed,
                            fontWeight: FontWeight.w600,
                            fontSize: 12)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ] else ...[
          // Informational banner for regular members
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: TaborTheme.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline,
                  size: 16, color: TaborTheme.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Showing church reverends and their contact information.',
                  style: TextStyle(
                      fontSize: 12,
                      color: TaborTheme.primary,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ]),
          ),
        ],

        // List
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: TaborTheme.primary))
              : _filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            memberOnly
                                ? Icons.church_outlined
                                : Icons.people_outline,
                            size: 64,
                            color: TaborTheme.textLight,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            memberOnly
                                ? 'No reverends found'
                                : 'No members found',
                            style: const TextStyle(
                                color: TaborTheme.textMed, fontSize: 15),
                          ),
                        ],
                      ))
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: TaborTheme.primary,
                      child: ListView.builder(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) => memberOnly
                            ? _ReverendCard(_filtered[i])
                            : _MemberCard(_filtered[i]),
                      ),
                    ),
        ),
      ]),
    );
  }
}

// ──────────────────────────────────────────────
// Reverend card — shown to regular members only.
// Displays name, title, and phone. No tap-to-detail.
// ──────────────────────────────────────────────
class _ReverendCard extends StatelessWidget {
  final Member m;
  const _ReverendCard(this.m);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        leading: CircleAvatar(
          radius: 26,
          backgroundColor: TaborTheme.primary.withOpacity(0.13),
          child: Text(
            m.initials,
            style: const TextStyle(
                color: TaborTheme.primary,
                fontWeight: FontWeight.w800,
                fontSize: 17),
          ),
        ),
        title: Text(
          m.fullName,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 3),
            Row(children: [
              const Icon(Icons.church, size: 12, color: TaborTheme.primary),
              const SizedBox(width: 4),
              const Text(
                'Reverend',
                style: TextStyle(
                    fontSize: 11,
                    color: TaborTheme.primary,
                    fontWeight: FontWeight.w600),
              ),
            ]),
            const SizedBox(height: 3),
            Row(children: [
              const Icon(Icons.phone, size: 12, color: TaborTheme.textLight),
              const SizedBox(width: 4),
              Text(
                m.mobile,
                style: const TextStyle(
                    fontSize: 12, color: TaborTheme.textMed),
              ),
            ]),
          ],
        ),
        // Call button
        trailing: InkWell(
          borderRadius: BorderRadius.circular(50),
          onTap: () => _showContact(context, m),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: TaborTheme.primary.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.phone,
                size: 18, color: TaborTheme.primary),
          ),
        ),
      ),
    );
  }

  void _showContact(BuildContext context, Member m) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(m.fullName,
            style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: TaborTheme.primary.withOpacity(0.13),
            child: Text(m.initials,
                style: const TextStyle(
                    color: TaborTheme.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 24)),
          ),
          const SizedBox(height: 16),
          Row(children: [
            const Icon(Icons.phone, color: TaborTheme.primary, size: 20),
            const SizedBox(width: 10),
            Text(m.mobile,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700)),
          ]),
          if (m.email.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.email, color: TaborTheme.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(m.email,
                    style: const TextStyle(fontSize: 14)),
              ),
            ]),
          ],
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Full member card — shown to admins and other
// privileged roles (unchanged from original).
// ──────────────────────────────────────────────
class _MemberCard extends StatelessWidget {
  final Member m;
  const _MemberCard(this.m);

  Color _color() {
    const map = {
      'Praise and Worship': Color(0xFF6C63FF),
      'Sunday School': Color(0xFFFF6B6B),
      'Youth Ministry': Color(0xFF2DB67A),
      'Hostessing': Color(0xFFFF9500),
      'Prayer Team': TaborTheme.primary,
      'Choir': Color(0xFFFF2D87),
    };
    return map[m.ministry] ?? TaborTheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final c = _color();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3))
          ]),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
            radius: 24,
            backgroundColor: c.withOpacity(0.15),
            child: Text(m.initials,
                style: TextStyle(
                    color: c,
                    fontWeight: FontWeight.w800,
                    fontSize: 16))),
        title: Text(m.fullName,
            style: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 2),
          Row(children: [
            Icon(Icons.church, size: 12, color: c),
            const SizedBox(width: 4),
            Flexible(
              child: Text(m.ministry,
                  style: TextStyle(
                      fontSize: 11,
                      color: c,
                      fontWeight: FontWeight.w600)),
            )
          ]),
          const SizedBox(height: 2),
          Row(children: [
            const Icon(Icons.phone, size: 12, color: TaborTheme.textLight),
            const SizedBox(width: 4),
            Text(m.mobile,
                style: const TextStyle(
                    fontSize: 11, color: TaborTheme.textMed)),
          ]),
        ]),
        trailing: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                color: TaborTheme.success.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8)),
            child: Text(
                m.memberStatus.isEmpty ? 'Active' : m.memberStatus,
                style: const TextStyle(
                    color: TaborTheme.success,
                    fontSize: 10,
                    fontWeight: FontWeight.w700))),
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _MemberSheet(m),
        ),
      ),
    );
  }
}

class _MemberSheet extends StatelessWidget {
  final Member m;
  const _MemberSheet(this.m);

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
      initialChildSize: 0.65,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (_, ctrl) => Container(
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(28))),
          child: ListView(
              controller: ctrl,
              padding: const EdgeInsets.all(24),
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 20),
                Center(
                    child: CircleAvatar(
                        radius: 40,
                        backgroundColor:
                            TaborTheme.primary.withOpacity(0.15),
                        child: Text(m.initials,
                            style: const TextStyle(
                                color: TaborTheme.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 28)))),
                const SizedBox(height: 12),
                Center(
                    child: Text(m.fullName,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800))),
                Center(
                    child: Text(m.ministry,
                        style: const TextStyle(
                            color: TaborTheme.primary,
                            fontWeight: FontWeight.w600))),
                const SizedBox(height: 20),
                const Divider(),
                _Row(Icons.phone, 'Phone', m.mobile),
                _Row(Icons.email, 'Email', m.email),
                _Row(Icons.wc, 'Gender', m.gender),
                _Row(Icons.cake, 'Birthday', m.birthday),
                _Row(Icons.location_on, 'Kebele', m.kebele),
                _Row(Icons.location_city, 'Subcity', m.subcity),
                _Row(Icons.school, 'Education', m.eduLevel),
                _Row(Icons.favorite, 'Marital Status', m.maritalStatus),
                _Row(Icons.church, 'Church Course', m.churchCourse),
                _Row(Icons.flag, 'Place of Birth', m.pob),
                _Row(Icons.calendar_today, 'Member Since',
                    m.date.split(' ')[0]),
              ])));
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _Row(this.icon, this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(icon, size: 18, color: TaborTheme.primary),
        const SizedBox(width: 12),
        Text('$label: ',
            style: const TextStyle(
                color: TaborTheme.textLight,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
        Expanded(
            child: Text(value.isEmpty ? '—' : value,
                style: const TextStyle(
                    color: TaborTheme.textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w700))),
      ]));
}
