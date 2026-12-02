// ============================================================
// groups_tab.dart — Groups Tab (Family Groups + Ministry Groups)
// Members see only their groups. Reverend/Elder see all.
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import 'family_group_detail.dart';
import 'subgroup_detail.dart';

class GroupsTab extends StatefulWidget {
  const GroupsTab({super.key});
  @override
  State<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends State<GroupsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List<FamilyGroup> _familyGroups = [];
  List<GroupCategory> _categories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final mobile = auth.currentMember!.mobile;
    final viewAll = auth.canViewAllGroups;

    final results = await Future.wait([
      ApiService.getFamilyGroups(mobile: mobile, viewAll: viewAll),
      ApiService.getGroupCategories(mobile: mobile, viewAll: viewAll),
    ]);

    if (mounted) {
      setState(() {
        _familyGroups = results[0] as List<FamilyGroup>;
        _categories   = results[1] as List<GroupCategory>;
        _loading      = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Groups'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load)
        ],
        bottom: TabBar(
          controller: _tab,
          indicatorColor: TaborTheme.accent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(icon: Icon(Icons.family_restroom, size: 18), text: 'Family'),
            Tab(icon: Icon(Icons.groups, size: 18), text: 'Ministry'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
          : TabBarView(controller: _tab, children: [
              _FamilyGroupList(groups: _familyGroups, onRefresh: _load),
              _MinistryGroupList(categories: _categories, onRefresh: _load),
            ]),
    );
  }
}

// ── Family Group List ─────────────────────────────────────────────────────────
class _FamilyGroupList extends StatelessWidget {
  final List<FamilyGroup> groups;
  final VoidCallback onRefresh;
  const _FamilyGroupList({required this.groups, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return const Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.family_restroom, size: 64, color: TaborTheme.textLight),
          SizedBox(height: 16),
          Text('No family groups yet',
              style: TextStyle(color: TaborTheme.textMed, fontSize: 15)),
        ]),
      );
    }
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      color: TaborTheme.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: groups.length,
        itemBuilder: (_, i) {
          final g = groups[i];
          return _GroupCard(
            icon: Icons.family_restroom,
            color: TaborTheme.primary,
            title: g.name,
            subtitle: '${g.members.length} member${g.members.length == 1 ? '' : 's'}',
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => FamilyGroupDetail(group: g))),
          );
        },
      ),
    );
  }
}

// ── Ministry Group List ───────────────────────────────────────────────────────
class _MinistryGroupList extends StatelessWidget {
  final List<GroupCategory> categories;
  final VoidCallback onRefresh;
  const _MinistryGroupList({required this.categories, required this.onRefresh});

  static const _colors = [
    Color(0xFF6C63FF), Color(0xFFFF6B6B), Color(0xFF2DB67A),
    Color(0xFFFF9500), TaborTheme.primary, Color(0xFFFF2D87),
  ];

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return const Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.groups, size: 64, color: TaborTheme.textLight),
          SizedBox(height: 16),
          Text('No ministry groups yet',
              style: TextStyle(color: TaborTheme.textMed, fontSize: 15)),
        ]),
      );
    }
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      color: TaborTheme.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: categories.length,
        itemBuilder: (_, i) {
          final cat = categories[i];
          final color = _colors[i % _colors.length];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category header
              Padding(
                padding: const EdgeInsets.only(bottom: 8, top: 4),
                child: Row(children: [
                  Container(width: 4, height: 18,
                      decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 8),
                  Text(cat.name,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15, color: color)),
                  const SizedBox(width: 8),
                  Text('(${cat.subgroups.length} subgroups)',
                      style: const TextStyle(
                          fontSize: 11, color: TaborTheme.textLight)),
                ]),
              ),
              // Subgroups
              ...cat.subgroups.map((sub) => _GroupCard(
                icon: Icons.group,
                color: color,
                title: sub.name,
                subtitle: sub.description.isNotEmpty
                    ? sub.description : '${sub.memberMobiles.length} members',
                onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => SubgroupDetail(subgroup: sub, color: color))),
              )),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback onTap;
  const _GroupCard({
    required this.icon, required this.color,
    required this.title, required this.subtitle, required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10, offset: const Offset(0, 3))]),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 14)),
            Text(subtitle, style: const TextStyle(
                fontSize: 11, color: TaborTheme.textMed)),
          ],
        )),
        const Icon(Icons.chevron_right, color: TaborTheme.textLight),
      ]),
    ),
  );
}
