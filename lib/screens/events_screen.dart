// ============================================================
// events_screen.dart — Church Events Screen
// ============================================================
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});
  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  List<ChurchEvent> _events = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final e = await ApiService.getEvents();
    if (mounted) setState(() { _events = e; _loading = false; });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: const Text('Church Events'),
          actions: [
            IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _load)
          ]),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                  color: TaborTheme.primary))
          : RefreshIndicator(
              onRefresh: _load,
              color: TaborTheme.primary,
              child: _events.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.event_busy,
                              size: 64, color: TaborTheme.textLight),
                          SizedBox(height: 16),
                          Text('No events at this time',
                              style: TextStyle(
                                  color: TaborTheme.textMed,
                                  fontSize: 15)),
                        ],
                      ))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _events.length,
                      itemBuilder: (_, i) =>
                          _EventCard(_events[i]))));
}

class _EventCard extends StatelessWidget {
  final ChurchEvent e;
  const _EventCard(this.e);

  static const _months = [
    '', 'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
  ];

  String _month(String d) {
    try {
      return _months[int.parse(d.split('-')[1])];
    } catch (_) {
      return '';
    }
  }

  String _day(String d) {
    try {
      return d.split('-')[2];
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ]),
      child:
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [TaborTheme.primary, TaborTheme.primaryLight]),
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
              Text(e.title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.calendar_today,
                    color: Colors.white60, size: 12),
                const SizedBox(width: 4),
                Text(e.date,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 11)),
              ]),
            ])),
            Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12)),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                  Text(_day(e.date),
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 20)),
                  Text(_month(e.date),
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 9)),
                ])),
          ]),
        ),
        Padding(
            padding: const EdgeInsets.all(16),
            child: Text(e.content,
                style: const TextStyle(
                    color: TaborTheme.textMed,
                    fontSize: 14,
                    height: 1.5))),
      ]));
}
