// ============================================================
// notifications_screen.dart — In-app notifications
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _list = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final n = await ApiService.getNotifications(mobile: mobile);
    if (mounted) setState(() { _list = n; _loading = false; });
  }

  static const _typeColors = {
    'sermon': TaborTheme.accent,
    'group_message': TaborTheme.primary,
    'direct_message': Color(0xFF6C63FF),
    'schedule': Color(0xFF2DB67A),
    'group_update': Color(0xFFFF9500),
  };

  static const _typeIcons = {
    'sermon': Icons.menu_book,
    'group_message': Icons.groups,
    'direct_message': Icons.message,
    'schedule': Icons.calendar_month,
    'group_update': Icons.update,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Notifications'),
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
        : _list.isEmpty
            ? const Center(
                child: Column(mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                  Icon(Icons.notifications_none, size: 64,
                      color: TaborTheme.textLight),
                  SizedBox(height: 16),
                  Text('No notifications yet',
                      style: TextStyle(color: TaborTheme.textMed, fontSize: 15)),
                ]))
            : RefreshIndicator(
                onRefresh: _load,
                color: TaborTheme.primary,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _list.length,
                  itemBuilder: (_, i) {
                    final n = _list[i];
                    final c = _typeColors[n.type] ?? TaborTheme.primary;
                    final ic = _typeIcons[n.type] ?? Icons.notifications;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                          color: n.isRead
                              ? Colors.white
                              : TaborTheme.primary.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(14),
                          border: n.isRead ? null : Border.all(
                              color: TaborTheme.primary.withOpacity(0.15)),
                          boxShadow: [BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 8)]),
                      child: ListTile(
                        leading: Container(
                          width: 42, height: 42,
                          decoration: BoxDecoration(
                              color: c.withOpacity(0.12),
                              shape: BoxShape.circle),
                          child: Icon(ic, color: c, size: 20),
                        ),
                        title: Text(n.title,
                            style: TextStyle(
                                fontWeight: n.isRead
                                    ? FontWeight.w600 : FontWeight.w800,
                                fontSize: 13)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11, color: TaborTheme.textMed)),
                            Text(n.createdAt,
                                style: const TextStyle(
                                    fontSize: 10, color: TaborTheme.textLight)),
                          ],
                        ),
                        trailing: n.isRead ? null : Container(
                          width: 8, height: 8,
                          decoration: const BoxDecoration(
                              color: TaborTheme.primary, shape: BoxShape.circle),
                        ),
                      ),
                    );
                  },
                ),
              ),
  );
}
