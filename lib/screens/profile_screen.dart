// ============================================================
// profile_screen.dart — Member Profile & Giving History
// Added: Change Password action card
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'letter_request_screen.dart';
import 'my_letter_requests_screen.dart';
import 'change_password_screen.dart';   // ← NEW

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final member = context.watch<AuthProvider>().currentMember;
    return Scaffold(
      backgroundColor: TaborTheme.background,
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 230,
          pinned: true,
          backgroundColor: TaborTheme.primary,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                    colors: [TaborTheme.primary, Color(0xFF131A4F)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
              ),
              child: SafeArea(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                    const SizedBox(height: 20),
                    CircleAvatar(
                        radius: 46,
                        backgroundColor: TaborTheme.accent,
                        child: Text(member?.initials ?? 'M',
                            style: const TextStyle(
                                color: TaborTheme.primary,
                                fontWeight: FontWeight.w900,
                                fontSize: 34))),
                    const SizedBox(height: 12),
                    Text(member?.fullName ?? 'Member',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                    if (member?.ministry.isNotEmpty == true)
                      Text(member!.ministry,
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 13)),
                    const SizedBox(height: 4),
                    if (member?.mobile.isNotEmpty == true)
                      Text(member!.mobile,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12)),
                  ])),
            ),
          ),
          title: const Text('My Profile'),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
              delegate: SliverChildListDelegate([
            // Personal Info
            _InfoCard(title: 'Personal Info', icon: Icons.person_outline,
                children: [
              _InfoRow('Phone', member?.mobile ?? ''),
              _InfoRow('Email', member?.email ?? ''),
              _InfoRow('Birthday', member?.birthday ?? ''),
              _InfoRow('Gender', member?.gender ?? ''),
              _InfoRow('Marital Status', member?.maritalStatus ?? ''),
              _InfoRow('Place of Birth', member?.pob ?? ''),
            ]),
            const SizedBox(height: 16),

            // Address Info
            _InfoCard(title: 'Address', icon: Icons.location_on_outlined,
                children: [
              _InfoRow('Subcity', member?.subcity ?? ''),
              _InfoRow('Kebele', member?.kebele ?? ''),
              _InfoRow('Village', member?.village ?? ''),
            ]),
            const SizedBox(height: 16),

            // Church Info
            _InfoCard(title: 'Church Info', icon: Icons.church_outlined,
                children: [
              _InfoRow('Ministry', member?.ministry ?? ''),
              _InfoRow('Education', member?.eduLevel ?? ''),
              _InfoRow('Church Course', member?.churchCourse ?? ''),
              _InfoRow('Status', member?.memberStatus ?? ''),
              _InfoRow('Member Since',
                  (member?.date ?? '').split(' ')[0]),
            ]),
            const SizedBox(height: 16),

            // Action cards
            _ActionCard(
                icon: Icons.description_outlined,
                label: 'Request a Letter',
                subtitle: 'Membership, recommendation, etc.',
                color: const Color(0xFF6C63FF),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const LetterRequestScreen()))),
            const SizedBox(height: 10),
            _ActionCard(
                icon: Icons.inbox_rounded,
                label: 'My Letter Requests',
                subtitle: 'Track status — Pending, Ready, Rejected...',
                color: TaborTheme.primary,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MyLetterRequestsScreen()))),
            const SizedBox(height: 10),
            _ActionCard(
                icon: Icons.history_rounded,
                label: 'Giving History',
                subtitle: 'View your tithe & offering records',
                color: TaborTheme.success,
                onTap: () {
                  if (member != null) {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                GivingHistoryScreen(mobile: member.mobile)));
                  }
                }),
            const SizedBox(height: 10),

            // ── NEW: Change Password ──────────────────────────────────────
            _ActionCard(
                icon: Icons.lock_reset_outlined,
                label: 'Change Password',
                subtitle: 'Update your login password',
                color: const Color(0xFFFF9500),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ChangePasswordScreen()))),
            // ─────────────────────────────────────────────────────────────

            const SizedBox(height: 24),

            // Sign out
            SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await context.read<AuthProvider>().logout();
                    if (context.mounted) {
                      Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()));
                    }
                  },
                  icon: const Icon(Icons.logout, color: TaborTheme.error),
                  label: const Text('Sign Out',
                      style: TextStyle(color: TaborTheme.error)),
                  style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: TaborTheme.error),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                )),
            const SizedBox(height: 40),
          ])),
        ),
      ]),
    );
  }
}

// ── Giving History Screen ─────────────────────────────────────────────────────
class GivingHistoryScreen extends StatefulWidget {
  final String mobile;
  const GivingHistoryScreen({super.key, required this.mobile});
  @override
  State<GivingHistoryScreen> createState() => _GivingHistoryScreenState();
}

class _GivingHistoryScreenState extends State<GivingHistoryScreen> {
  List<GivingRecord> _history = [];
  Map<String, dynamic> _totals = {};
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = false; });
    final result = await ApiService.getGivingHistory(widget.mobile);
    if (mounted) {
      setState(() {
        _loading = false;
        if (result['success'] == true) {
          _history = result['history'] as List<GivingRecord>;
          _totals  = result['totals']  as Map<String, dynamic>;
        } else {
          _error = true;
        }
      });
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'Tithe':        return TaborTheme.primary;
      case 'Offering':     return TaborTheme.success;
      case 'Special Gift': return const Color(0xFF6C63FF);
      default:             return TaborTheme.textMed;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: const Text('Giving History'),
          actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
          : _error
              ? Center(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                    const Icon(Icons.cloud_off, size: 64, color: TaborTheme.textLight),
                    const SizedBox(height: 16),
                    const Text('Could not load giving history',
                        style: TextStyle(color: TaborTheme.textMed)),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: _load, child: const Text('Retry')),
                  ]))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: TaborTheme.primary,
                  child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                    if (_totals.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [TaborTheme.primary, TaborTheme.primaryLight],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight),
                            borderRadius: BorderRadius.circular(20)),
                        child: Column(children: [
                          const Text('Total Contributions',
                              style: TextStyle(color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('ETB ${_totals['grand'] ?? 0}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 12),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                            _TotalChip('Tithe',    '${_totals['tithe']    ?? 0}'),
                            _TotalChip('Offering', '${_totals['offering'] ?? 0}'),
                            _TotalChip('Special',  '${_totals['giving']   ?? 0}'),
                          ]),
                        ]),
                      ),

                    if (_history.isEmpty)
                      const Center(
                          child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Column(children: [
                          Icon(Icons.receipt_long, size: 64,
                              color: TaborTheme.textLight),
                          SizedBox(height: 16),
                          Text('No giving records found',
                              style: TextStyle(
                                  color: TaborTheme.textMed, fontSize: 15)),
                        ]),
                      ))
                    else
                      ..._history.map((r) => Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 8)
                              ]),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: _typeColor(r.type).withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(12)),
                                child: Icon(Icons.volunteer_activism,
                                    color: _typeColor(r.type), size: 20)),
                            title: Row(children: [
                              Text(r.type,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: _typeColor(r.type),
                                      fontSize: 13)),
                              if (r.purpose.isNotEmpty) ...[
                                const Text(' · ',
                                    style: TextStyle(
                                        color: TaborTheme.textLight)),
                                Flexible(
                                    child: Text(r.purpose,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: TaborTheme.textMed),
                                        overflow: TextOverflow.ellipsis)),
                              ],
                            ]),
                            subtitle: Text(r.payTime,
                                style: const TextStyle(
                                    fontSize: 11, color: TaborTheme.textLight)),
                            trailing: Text('ETB ${r.amount}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: TaborTheme.textDark)),
                          ))),
                  ])));
}

class _TotalChip extends StatelessWidget {
  final String label, amount;
  const _TotalChip(this.label, this.amount);
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(label,
            style: const TextStyle(color: Colors.white60, fontSize: 11)),
        Text('ETB $amount',
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13)),
      ]);
}

// ── Shared widgets ─────────────────────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const _InfoCard({required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) => Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(children: [
              Icon(icon, color: TaborTheme.primary, size: 20),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: TaborTheme.textDark)),
            ])),
        const Divider(height: 1),
        ...children,
      ]));
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(
                    color: TaborTheme.textLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w600))),
        Expanded(
            child: Text(value.isEmpty ? '—' : value,
                style: const TextStyle(
                    color: TaborTheme.textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600))),
      ]));
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label, subtitle;
  final Color color;
  final VoidCallback onTap;
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)
            ]),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 22)),
          title: Text(label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(subtitle,
              style: const TextStyle(color: TaborTheme.textMed, fontSize: 12)),
          trailing: const Icon(Icons.chevron_right, color: TaborTheme.textLight),
        ),
      ));
}