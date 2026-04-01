import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/notification_service.dart';
import '../services/winner_submission_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AdminWinnersScreen
// Realtime admin panel for managing winner payment claims via Supabase.
// ─────────────────────────────────────────────────────────────────────────────
class AdminWinnersScreen extends StatefulWidget {
  const AdminWinnersScreen({super.key});

  @override
  State<AdminWinnersScreen> createState() => _AdminWinnersScreenState();
}

class _AdminWinnersScreenState extends State<AdminWinnersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WinnerSubmissionService.instance.markAdminAlertsRead();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
        title: const Text('Winner Claims',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // Unread alert badge
          StreamBuilder<int>(
            stream: WinnerSubmissionService.instance.getAdminAlertCountStream(),
            builder: (ctx, snap) {
              final count = snap.data ?? 0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined, color: Colors.white),
                    onPressed: _showBroadcastDialog,
                    tooltip: 'Send notification to all users',
                  ),
                  if (count > 0)
                    Positioned(
                      top: 8, right: 8,
                      child: Container(
                        width: 16, height: 16,
                        decoration: const BoxDecoration(
                            color: Colors.redAccent, shape: BoxShape.circle),
                        child: Center(
                          child: Text('$count',
                              style: const TextStyle(color: Colors.white, fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(width: 4),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF6C63FF),
          unselectedLabelColor: Colors.white38,
          indicatorColor: const Color(0xFF6C63FF),
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Paid'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ClaimsList(
            stream: WinnerSubmissionService.instance.getPendingClaimsStream(),
            emptyMessage: 'No pending claims',
          ),
          _ClaimsList(
            stream: WinnerSubmissionService.instance.getPaidClaimsStream(),
            emptyMessage: 'No paid claims yet',
          ),
          _ClaimsList(
            stream: WinnerSubmissionService.instance.getAllClaimsStream(),
            emptyMessage: 'No claims yet',
          ),
        ],
      ),
    );
  }

  // ── Broadcast dialog ──────────────────────────────────────────────────────
  void _showBroadcastDialog() {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => _StyledDialog(
        title: '📢 Notify All Users',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogField(titleCtrl, 'Notification title', maxLines: 1),
            const SizedBox(height: 12),
            _dialogField(bodyCtrl, 'Message body...', maxLines: 4),
          ],
        ),
        onConfirm: () async {
          final t = titleCtrl.text.trim();
          final b = bodyCtrl.text.trim();
          if (t.isEmpty || b.isEmpty) return;
          Navigator.pop(ctx);
          await NotificationService.instance.broadcastToAll(title: t, body: b);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(_snackBar(
                '📢 Broadcast sent to all users!', const Color(0xFF6C63FF)));
          }
        },
        confirmLabel: 'Send to All',
        confirmColor: const Color(0xFF6C63FF),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ClaimsList — Realtime list widget
// ─────────────────────────────────────────────────────────────────────────────
class _ClaimsList extends StatelessWidget {
  final Stream<List<Map<String, dynamic>>> stream;
  final String emptyMessage;

  const _ClaimsList({required this.stream, required this.emptyMessage});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)));
        }
        final claims = snapshot.data ?? [];
        if (claims.isEmpty) {
          return _emptyState(emptyMessage);
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: claims.length,
          itemBuilder: (ctx, i) => _ClaimCard(data: claims[i]),
        );
      },
    );
  }

  Widget _emptyState(String msg) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inbox_outlined, color: Colors.white12, size: 72),
            const SizedBox(height: 14),
            Text(msg, style: const TextStyle(color: Colors.white30, fontSize: 16)),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// _ClaimCard — Individual winner claim card
// ─────────────────────────────────────────────────────────────────────────────
class _ClaimCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ClaimCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'pending';
    final rank = (data['rank'] as num?)?.toInt() ?? 0;
    final prizeAmount = (data['prize_amount'] as num?)?.toDouble() ?? 0;
    final submittedAt = data['submitted_at'] != null
        ? DateTime.tryParse(data['submitted_at'])
        : null;
    final claimId = data['id'] as String? ?? '';

    final rankColor = _rankColor(rank);
    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: rankColor.withOpacity(0.25), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: rankColor.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                _rankBadge(rank, rankColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['user_name'] ?? 'Unknown',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      if (submittedAt != null)
                        Text(_formatDate(submittedAt),
                            style: const TextStyle(color: Colors.white38, fontSize: 11)),
                    ],
                  ),
                ),
                _statusChip(status, statusColor),
              ],
            ),
          ),

          // ── Body ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Prize row
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.green.withOpacity(0.25)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('💰 ', style: TextStyle(fontSize: 18)),
                      Text('₦${prizeAmount.toStringAsFixed(0)}',
                          style: const TextStyle(
                              color: Colors.greenAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 22)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Bank details
                _detailRow(Icons.account_balance_outlined, 'Bank',
                    data['bank_name'] ?? '-'),
                const SizedBox(height: 8),
                _copyableRow(context, Icons.tag, 'Account No.',
                    data['account_number'] ?? '-'),
                const SizedBox(height: 8),
                _detailRow(Icons.person_outline, 'Account Name',
                    data['account_name'] ?? '-'),
                const SizedBox(height: 8),
                _copyableRow(context, Icons.phone_outlined, 'Phone',
                    data['phone_number'] ?? '-'),
                const SizedBox(height: 8),
                _detailRow(Icons.leaderboard_outlined, 'Score',
                    '${data['score'] ?? 0} pts'),

                if ((data['admin_note'] as String?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  _detailRow(Icons.note_outlined, 'Note', data['admin_note']),
                ],

                // ── Action buttons (pending only) ──
                if (status == 'pending') ...[
                  const SizedBox(height: 16),
                  const Divider(color: Colors.white12),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _actionButton(
                          label: 'Reject',
                          icon: Icons.close_rounded,
                          color: Colors.redAccent,
                          outlined: true,
                          onTap: () => _showRejectDialog(context, claimId, data),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: _actionButton(
                          label: 'Mark as Paid',
                          icon: Icons.check_circle_outline_rounded,
                          color: Colors.green,
                          outlined: false,
                          onTap: () => _showMarkPaidDialog(context, claimId, data),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Mark paid dialog ──────────────────────────────────────────────────────
  void _showMarkPaidDialog(
      BuildContext context, String claimId, Map<String, dynamic> data) {
    final noteCtrl = TextEditingController();
    final prizeAmount = (data['prize_amount'] as num).toDouble();
    showDialog(
      context: context,
      builder: (ctx) => _StyledDialog(
        title: '✅ Confirm Payment',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                children: [
                  const TextSpan(text: 'Mark payment of '),
                  TextSpan(
                      text: '₦${prizeAmount.toStringAsFixed(0)}',
                      style: const TextStyle(
                          color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                  TextSpan(text: ' to ${data['user_name']} as sent?'),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _dialogField(noteCtrl, 'Transfer ref / note (optional)', maxLines: 2),
          ],
        ),
        onConfirm: () async {
          Navigator.pop(ctx);
          await WinnerSubmissionService.instance.markAsPaid(
            claimId: claimId,
            userId: data['user_id'],
            userName: data['user_name'],
            prizeAmount: prizeAmount,
            adminNote: noteCtrl.text.trim(),
          );
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                _snackBar('✅ Marked as paid & winner notified', Colors.green));
          }
        },
        confirmLabel: 'Confirm Paid',
        confirmColor: Colors.green,
      ),
    );
  }

  // ── Reject dialog ─────────────────────────────────────────────────────────
  void _showRejectDialog(
      BuildContext context, String claimId, Map<String, dynamic> data) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => _StyledDialog(
        title: '❌ Reject Claim',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reject ${data['user_name']}\'s claim? They will be notified.',
                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5)),
            const SizedBox(height: 14),
            _dialogField(reasonCtrl, 'Reason for rejection (required)', maxLines: 3),
          ],
        ),
        onConfirm: () async {
          if (reasonCtrl.text.trim().isEmpty) return;
          Navigator.pop(ctx);
          await WinnerSubmissionService.instance.rejectClaim(
            claimId: claimId,
            userId: data['user_id'],
            userName: data['user_name'],
            reason: reasonCtrl.text.trim(),
          );
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                _snackBar('Claim rejected & user notified', Colors.redAccent));
          }
        },
        confirmLabel: 'Reject',
        confirmColor: Colors.redAccent,
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  Widget _rankBadge(int rank, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Text('#$rank',
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 16)),
      );

  Widget _statusChip(String status, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Text(status.toUpperCase(),
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.bold,
                letterSpacing: 0.8)),
      );

  Widget _detailRow(IconData icon, String label, String value) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white24, size: 16),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(color: Colors.white38, fontSize: 13)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ],
      );

  Widget _copyableRow(
      BuildContext context, IconData icon, String label, String value) =>
      Row(
        children: [
          Icon(icon, color: Colors.white24, size: 16),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(color: Colors.white38, fontSize: 13)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
          ),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('$label copied!'),
                duration: const Duration(seconds: 1),
                backgroundColor: const Color(0xFF6C63FF),
                behavior: SnackBarBehavior.floating,
              ));
            },
            child: const Icon(Icons.copy_rounded, color: Colors.white38, size: 15),
          ),
        ],
      );

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required bool outlined,
    required VoidCallback onTap,
  }) {
    return outlined
        ? OutlinedButton.icon(
            onPressed: onTap,
            icon: Icon(icon, size: 16),
            label: Text(label),
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          )
        : ElevatedButton.icon(
            onPressed: onTap,
            icon: Icon(icon, size: 16),
            label: Text(label),
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
          );
  }

  Color _rankColor(int rank) {
    switch (rank) {
      case 1: return const Color(0xFFFFD700);
      case 2: return const Color(0xFFC0C0C0);
      case 3: return const Color(0xFFCD7F32);
      case 4: return Colors.green;
      default: return Colors.blue;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'paid': return Colors.green;
      case 'rejected': return Colors.redAccent;
      default: return Colors.orange;
    }
  }

  String _formatDate(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year} '
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared helpers
// ─────────────────────────────────────────────────────────────────────────────
class _StyledDialog extends StatelessWidget {
  final String title;
  final Widget content;
  final VoidCallback onConfirm;
  final String confirmLabel;
  final Color confirmColor;

  const _StyledDialog({
    required this.title,
    required this.content,
    required this.onConfirm,
    required this.confirmLabel,
    required this.confirmColor,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1A1A2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      content: content,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
        ),
        ElevatedButton(
          onPressed: onConfirm,
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(confirmLabel,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

Widget _dialogField(TextEditingController ctrl, String hint, {int maxLines = 1}) =>
    TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: const Color(0xFF0F0F1A),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF2A2A3E))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF2A2A3E))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                const BorderSide(color: Color(0xFF6C63FF), width: 2)),
      ),
    );

SnackBar _snackBar(String msg, Color color) => SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );