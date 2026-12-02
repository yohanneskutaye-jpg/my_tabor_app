// ============================================================
// my_letter_requests_screen.dart
// Members see all their submitted letter requests with live
// status, secretary notes, and colour-coded status badges.
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'letter_request_screen.dart';

class MyLetterRequestsScreen extends StatefulWidget {
  const MyLetterRequestsScreen({super.key});
  @override
  State<MyLetterRequestsScreen> createState() => _MyLetterRequestsScreenState();
}

class _MyLetterRequestsScreenState extends State<MyLetterRequestsScreen> {
  List<LetterRequest> _requests = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final mobile = context.read<AuthProvider>().currentMember!.mobile;
    final list = await ApiService.getMyLetterRequests(mobile);
    if (mounted) setState(() { _requests = list; _loading = false; });
  }

  // ── Status colours & icons ────────────────────────────────────────────────
  static const _statusColor = {
    'Pending':    Color(0xFFFF9500),
    'Processing': Color(0xFF1E2A6E),
    'Ready':      Color(0xFF2DB67A),
    'Delivered':  Color(0xFF9EA3BF),
    'Rejected':   Color(0xFFE53935),
  };

  static const _statusIcon = {
    'Pending':    Icons.hourglass_empty_rounded,
    'Processing': Icons.autorenew_rounded,
    'Ready':      Icons.check_circle_rounded,
    'Delivered':  Icons.done_all_rounded,
    'Rejected':   Icons.cancel_rounded,
  };

  static const _statusMsg = {
    'Pending':    'Your request has been received and is waiting to be processed.',
    'Processing': 'The church office is currently preparing your letter.',
    'Ready':      'Your letter is ready! Visit the church office to collect it.',
    'Delivered':  'Your letter has been delivered.',
    'Rejected':   'Your request was not approved. See the note below for details.',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('My Letter Requests'),
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          tooltip: 'New Request',
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(
                builder: (_) => const LetterRequestScreen()));
            _load(); // refresh after returning
          },
        ),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: TaborTheme.primary))
        : _requests.isEmpty
            ? _EmptyState(onNew: () async {
                await Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const LetterRequestScreen()));
                _load();
              })
            : RefreshIndicator(
                onRefresh: _load,
                color: TaborTheme.primary,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _requests.length,
                  itemBuilder: (_, i) => _RequestCard(
                    request: _requests[i],
                    statusColor: _statusColor,
                    statusIcon: _statusIcon,
                    statusMsg: _statusMsg,
                  ),
                ),
              ),
  );
}

// ── Request Card ──────────────────────────────────────────────────────────────
class _RequestCard extends StatelessWidget {
  final LetterRequest request;
  final Map<String, Color> statusColor;
  final Map<String, IconData> statusIcon;
  final Map<String, String> statusMsg;

  const _RequestCard({
    required this.request,
    required this.statusColor,
    required this.statusIcon,
    required this.statusMsg,
  });

  @override
  Widget build(BuildContext context) {
    final status = request.status;
    final color  = statusColor[status] ?? TaborTheme.primary;
    final icon   = statusIcon[status]  ?? Icons.description;
    final msg    = statusMsg[status]   ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Header ─────────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.07),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.description_outlined, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.letterType,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14, color: TaborTheme.textDark)),
                Text('Submitted: ${request.requestDate.length > 10
                    ? request.requestDate.substring(0, 10)
                    : request.requestDate}',
                    style: const TextStyle(
                        fontSize: 11, color: TaborTheme.textLight)),
              ],
            )),
            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: Colors.white, size: 12),
                const SizedBox(width: 4),
                Text(status,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11, fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
        ),

        // ── Body ───────────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // Status message
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withOpacity(0.2))),
              child: Row(children: [
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(msg,
                    style: TextStyle(
                        fontSize: 12, color: color,
                        fontWeight: FontWeight.w600, height: 1.4))),
              ]),
            ),

            // Purpose
            const SizedBox(height: 12),
            const Text('Purpose',
                style: TextStyle(
                    fontSize: 11, color: TaborTheme.textLight,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(request.purpose,
                style: const TextStyle(
                    fontSize: 13, color: TaborTheme.textDark, height: 1.4)),

            // Secretary note (if any)
            if (request.adminNote.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.rate_review_outlined,
                    size: 14, color: TaborTheme.textLight),
                const SizedBox(width: 6),
                const Text('Note from Secretary',
                    style: TextStyle(
                        fontSize: 11, color: TaborTheme.textLight,
                        fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: TaborTheme.background,
                    borderRadius: BorderRadius.circular(10)),
                child: Text(request.adminNote,
                    style: const TextStyle(
                        fontSize: 13, color: TaborTheme.textDark,
                        fontStyle: FontStyle.italic, height: 1.4)),
              ),
            ],

            // Ready: pickup reminder
            if (status == 'Ready') ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: const Color(0xFF2DB67A).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: const Color(0xFF2DB67A).withOpacity(0.3))),
                child: const Row(children: [
                  Icon(Icons.location_on, color: Color(0xFF2DB67A), size: 16),
                  SizedBox(width: 8),
                  Expanded(child: Text(
                      'Please visit the church office during working hours to collect your letter.',
                      style: TextStyle(
                          fontSize: 12, color: Color(0xFF2DB67A),
                          fontWeight: FontWeight.w600, height: 1.4))),
                ]),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onNew;
  const _EmptyState({required this.onNew});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 90, height: 90,
          decoration: BoxDecoration(
              color: TaborTheme.primary.withOpacity(0.08),
              shape: BoxShape.circle),
          child: const Icon(Icons.description_outlined,
              size: 48, color: TaborTheme.primary),
        ),
        const SizedBox(height: 20),
        const Text('No Letter Requests Yet',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800,
                color: TaborTheme.textDark)),
        const SizedBox(height: 10),
        const Text(
            'You have not submitted any letter requests.\nTap below to make your first request.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: TaborTheme.textMed, fontSize: 13, height: 1.5)),
        const SizedBox(height: 28),
        ElevatedButton.icon(
          onPressed: onNew,
          icon: const Icon(Icons.add),
          label: const Text('Request a Letter'),
        ),
      ]),
    ),
  );
}
