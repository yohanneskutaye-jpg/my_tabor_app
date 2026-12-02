// ============================================================
// home_screen.dart — Home Dashboard
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'letter_request_screen.dart';
import 'give_screen.dart';
import 'events_screen.dart';
import 'members_screen.dart';
import 'church_accounts_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Announcement> _announcements = [];
  List<ChurchEvent> _events = [];
  bool _loading = true;
  bool? _isLive;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      ApiService.checkConnection(),
      ApiService.getAnnouncements(),
      ApiService.getEvents(),
    ]);
    if (mounted) {
      setState(() {
        _isLive = results[0] as bool;
        _announcements = results[1] as List<Announcement>;
        _events = (results[2] as List<ChurchEvent>).take(3).toList();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth   = context.watch<AuthProvider>();
    final member = auth.currentMember;
    final isMemberOnly = auth.isMember;
    return Scaffold(
      backgroundColor: TaborTheme.background,
      body: RefreshIndicator(
        onRefresh: _load,
        color: TaborTheme.primary,
        child: CustomScrollView(slivers: [
          // ── Header ──────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            stretch: true,
            backgroundColor: TaborTheme.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [TaborTheme.primary, Color(0xFF131A4F)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          // ✅ Real Tabor Logo in app bar
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(11),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.15),
                                    blurRadius: 8)
                              ],
                            ),
                            padding: const EdgeInsets.all(5),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: Image.asset(
                                  'assets/images/tabor_logo.png',
                                  fit: BoxFit.contain),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('EECMY · TABOR',
                                  style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10,
                                      letterSpacing: 2)),
                              Text('Mekaneyesus Congregation',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                          const Spacer(),
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: TaborTheme.accent,
                            child: Text(
                              member?.initials ?? 'M',
                              style: const TextStyle(
                                  color: TaborTheme.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 16),
                        Text(
                          'Welcome, ${member?.fname ?? 'Member'}! 🙏',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800),
                        ),
                        Text(
                          member?.ministry ?? 'Tabor Congregation',
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 12),
                        ),
                        const SizedBox(height: 10),
                        // ✅ Live / Offline indicator — real API status
                        if (_isLive != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _isLive!
                                  ? Colors.green.withOpacity(0.2)
                                  : Colors.orange.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: _isLive!
                                      ? Colors.greenAccent
                                      : Colors.orangeAccent,
                                  width: 1),
                            ),
                            child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: _isLive!
                                            ? Colors.greenAccent
                                            : Colors.orangeAccent,
                                        shape: BoxShape.circle,
                                      )),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isLive!
                                        ? '🌐 Live — Connected to Database'
                                        : '📴 Offline — Using Sample Data',
                                    style: TextStyle(
                                        color: _isLive!
                                            ? Colors.greenAccent
                                            : Colors.orangeAccent,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ]),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Body ─────────────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Quick Actions
                const _SectionTitle('Quick Actions'),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    if (!isMemberOnly)
                    _QuickAction(
                        icon: Icons.volunteer_activism_rounded,
                        label: 'Give',
                        color: TaborTheme.success,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const GiveScreen()))),
                    _QuickAction(
                        icon: Icons.event_rounded,
                        label: 'Events',
                        color: TaborTheme.accent,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const EventsScreen()))),
                    _QuickAction(
                        icon: Icons.description_rounded,
                        label: 'Letter',
                        color: const Color(0xFF6C63FF),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    const LetterRequestScreen()))),
                    _QuickAction(
                        icon: Icons.people_rounded,
                        label: 'Members',
                        color: const Color(0xFFFF6B6B),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const MembersScreen()))),
                    _QuickAction(
                        icon: Icons.account_balance_rounded,
                        label: 'Accounts',
                        color: const Color(0xFF2DB67A),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ChurchAccountsScreen()))),
                    _QuickAction(
                        icon: Icons.notifications_rounded,
                        label: 'Alerts',
                        color: const Color(0xFF6C63FF),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const NotificationsScreen()))),
                  ],
                ),

                const SizedBox(height: 24),

                // Announcements
                const _SectionTitle('Church Messages'),
                const SizedBox(height: 12),
                if (_loading)
                  const Center(
                      child: CircularProgressIndicator(
                          color: TaborTheme.primary))
                else ...[
                  if (_announcements.isEmpty)
                    const _EmptyState('No announcements at this time')
                  else
                    ..._announcements.map((a) => _AnnouncementCard(a)),
                ],

                const SizedBox(height: 24),

                // Upcoming Events
                const _SectionTitle('Upcoming Events'),
                const SizedBox(height: 12),
                if (!_loading) ...[
                  if (_events.isEmpty)
                    const _EmptyState('No events at this time')
                  else
                    ..._events.map((e) => _EventCard(e)),
                ],

                const SizedBox(height: 80),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) => Text(title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: TaborTheme.textDark, fontWeight: FontWeight.w800));
}

class _EmptyState extends StatelessWidget {
  final String msg;
  const _EmptyState(this.msg);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(msg,
          style: const TextStyle(
              color: TaborTheme.textLight, fontSize: 13)));
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: color, size: 22)),
              const SizedBox(height: 6),
              Text(label,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: TaborTheme.textDark)),
            ]),
      ));
}

class _AnnouncementCard extends StatelessWidget {
  final Announcement ann;
  const _AnnouncementCard(this.ann);
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border:
            Border.all(color: TaborTheme.primary.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: TaborTheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.campaign_rounded,
                color: TaborTheme.primary, size: 22)),
        title: Text(ann.title,
            style: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle: Text(ann.content,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 12, color: TaborTheme.textMed)),
        trailing: Text(ann.times,
            style: const TextStyle(
                fontSize: 10, color: TaborTheme.textLight)),
      ));
}

class _EventCard extends StatelessWidget {
  final ChurchEvent event;
  const _EventCard(this.event);

  String _month(String date) {
    const m = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    try {
      return m[int.parse(date.split('-')[1])];
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) => Container(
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
      child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [
                          TaborTheme.primary,
                          TaborTheme.primaryLight
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(14)),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(event.date.split('-')[2],
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 18)),
                      Text(_month(event.date),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 9)),
                    ])),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(event.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(event.content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: TaborTheme.textMed)),
                ])),
          ])));
}
