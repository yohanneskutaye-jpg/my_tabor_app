// ============================================================
// main_nav.dart — Role-Aware Bottom Navigation (+ Groups tab)
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'events_screen.dart';
import 'members_screen.dart';
import 'profile_screen.dart';
import 'groups/groups_tab.dart';
import 'admin/admin_dashboard.dart';
import 'finance/finance_dashboard.dart';
import 'secretary/secretary_dashboard.dart';
import 'reverend/reverend_dashboard.dart';
import 'elder/elder_dashboard.dart';

class MainNav extends StatefulWidget {
  const MainNav({super.key});
  @override
  State<MainNav> createState() => _MainNavState();
}

class _MainNavState extends State<MainNav> {
  int _index = 0;

  List<_NavDef> _navItems(AppRole role) {
    final base = [
      _NavDef(icon: Icons.home_outlined, activeIcon: Icons.home_rounded,
          label: 'Home', screen: const HomeScreen()),
      _NavDef(icon: Icons.event_outlined, activeIcon: Icons.event_rounded,
          label: 'Events', screen: const EventsScreen()),
    ];

    // Role-specific middle tab
    if (role.isAdmin) {
      base.add(_NavDef(icon: Icons.admin_panel_settings_outlined,
          activeIcon: Icons.admin_panel_settings_rounded,
          label: 'Admin', screen: const AdminDashboard()));
    } else if (role.isFinance) {
      base.add(_NavDef(icon: Icons.account_balance_outlined,
          activeIcon: Icons.account_balance_rounded,
          label: 'Finance', screen: const FinanceDashboard()));
    } else if (role.isSecretary) {
      base.add(_NavDef(icon: Icons.assignment_outlined,
          activeIcon: Icons.assignment_rounded,
          label: 'Letters', screen: const SecretaryDashboard()));
    } else if (role.isReverend) {
      base.add(_NavDef(icon: Icons.menu_book_outlined,
          activeIcon: Icons.menu_book_rounded,
          label: 'Sermons', screen: const ReverendDashboard()));
    } else if (role.isElder) {
      base.add(_NavDef(icon: Icons.church_outlined,
          activeIcon: Icons.church_rounded,
          label: 'Ministry', screen: const ElderDashboard()));
    }
    // members: no middle tab

    // Groups tab — everyone gets it
    base.add(_NavDef(icon: Icons.groups_outlined,
        activeIcon: Icons.groups_rounded,
        label: 'Groups', screen: const GroupsTab()));

    base.addAll([
      _NavDef(icon: Icons.people_outline, activeIcon: Icons.people_rounded,
          label: 'Members', screen: const MembersScreen()),
      _NavDef(icon: Icons.person_outline, activeIcon: Icons.person_rounded,
          label: 'Profile', screen: const ProfileScreen()),
    ]);

    return base;
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().role;
    final items = _navItems(role);
    if (_index >= items.length) _index = 0;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: items.map((e) => e.screen).toList(),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20, offset: const Offset(0, -4))],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 64,
            child: Row(
              children: List.generate(items.length, (i) {
                final it = items[i];
                final active = i == _index;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _index = i),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: active
                                ? TaborTheme.primary.withOpacity(0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            active ? it.activeIcon : it.icon,
                            color: active
                                ? TaborTheme.primary : TaborTheme.textLight,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(it.label,
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: active
                                    ? FontWeight.w700 : FontWeight.w500,
                                color: active
                                    ? TaborTheme.primary : TaborTheme.textLight)),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavDef {
  final IconData icon, activeIcon;
  final String label;
  final Widget screen;
  const _NavDef({required this.icon, required this.activeIcon,
      required this.label, required this.screen});
}
