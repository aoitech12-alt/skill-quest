import 'package:supabase_flutter/supabase_flutter.dart';
import 'notification_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// WinnerSubmissionService
// Handles all winner payment claim logic with Supabase as backend.
// ─────────────────────────────────────────────────────────────────────────────
class WinnerSubmissionService {
  WinnerSubmissionService._();
  static final WinnerSubmissionService instance = WinnerSubmissionService._();

  final _supabase = Supabase.instance.client;

  // ── Submit a winner's payment claim ───────────────────────────────────────
  Future<void> submitClaim({
    required String userId,
    required String userName,
    required int rank,
    required int score,
    required double prizeAmount,
    required String rewardType, // 'money' or 'data'
    String bankName = '',
    String accountNumber = '',
    String accountName = '',
    String phoneNumber = '',
    String networkProvider = '', // e.g. 'MTN_DATA'
  }) async {
    // 1. Check for existing claim (prevent duplicates)
    final existing = await _supabase
        .from('winner_claims')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();

    if (existing != null) {
      throw Exception('You have already submitted a claim.');
    }

    // 2. Insert claim into Supabase as pending
    final inserted = await _supabase
        .from('winner_claims')
        .insert({
          'user_id': userId,
          'user_name': userName,
          'rank': rank,
          'score': score,
          'prize_amount': prizeAmount,
          'reward_type': rewardType,
          'network_provider': networkProvider,
          'bank_name': bankName,
          'account_number': accountNumber,
          'account_name': accountName,
          'phone_number': phoneNumber,
          'status': 'processing', // Indicates it's being auto-paid
          'admin_note': '',
          'submitted_at': DateTime.now().toIso8601String(),
        })
        .select('id')
        .single();

    final claimId = inserted['id'] as String;

    try {
      // 3. Trigger the Supabase Edge Function to process payment automatically
      final funcResponse = await _supabase.functions.invoke(
        'process-payout',
        body: {
          'claimId': claimId,
          'userId': userId,
          'rewardType': rewardType,
          'prizeAmount': prizeAmount,
          'bankCode': bankName, // Normally this should be a bank code like '044'. E.g mapped from bankName.
          'accountNumber': accountNumber,
          'phoneNumber': phoneNumber,
          'networkProvider': networkProvider,
        },
      );

      if (funcResponse.status != 200) {
        throw Exception('Auto-payout failed: ${funcResponse.data}');
      }

      // 4. Show success notification
      await NotificationService.instance.showInAppBanner(
        title: '✅ Reward Paid!',
        body: rewardType == 'money' 
            ? '₦${prizeAmount.toStringAsFixed(0)} has been sent to your bank account.'
            : '₦${prizeAmount.toStringAsFixed(0)} Data has been recharged to your phone.',
      );

    } catch (e) {
      // Revert status to pending or failed if payout failed so admin can see it
      await _supabase
          .from('winner_claims')
          .update({'status': 'failed', 'admin_note': 'Auto-pay failed: $e'})
          .eq('id', claimId);

      // Create admin alert since auto-pay failed
      await _supabase.from('admin_alerts').insert({
        'type': 'winner_claim_failed',
        'claim_id': claimId,
        'user_id': userId,
        'user_name': userName,
        'rank': rank,
        'prize_amount': prizeAmount,
        'message': 'Failed to auto-pay $userName (Rank #$rank). Manual intervention required.',
        'read': false,
        'created_at': DateTime.now().toIso8601String(),
      });

      throw Exception('Payment could not be processed automatically. It has been queued for manual review. Error: $e');
    }
  }

  // ── Mark as paid (admin) ──────────────────────────────────────────────────
  Future<void> markAsPaid({
    required String claimId,
    required String userId,
    required String userName,
    required double prizeAmount,
    String adminNote = '',
  }) async {
    await _supabase.from('winner_claims').update({
      'status': 'paid',
      'admin_note': adminNote,
      'paid_at': DateTime.now().toIso8601String(),
    }).eq('id', claimId);

    // Push notification to winner
    await NotificationService.instance.sendPushToUser(
      userId: userId,
      title: '💰 Payment Sent!',
      body: 'Congratulations $userName! ₦${prizeAmount.toStringAsFixed(0)} has been sent to your account.',
      data: {'type': 'payment_sent', 'claim_id': claimId},
    );
  }

  // ── Reject claim (admin) ──────────────────────────────────────────────────
  Future<void> rejectClaim({
    required String claimId,
    required String userId,
    required String userName,
    required String reason,
  }) async {
    await _supabase.from('winner_claims').update({
      'status': 'rejected',
      'admin_note': reason,
      'rejected_at': DateTime.now().toIso8601String(),
    }).eq('id', claimId);

    await NotificationService.instance.sendPushToUser(
      userId: userId,
      title: '❌ Claim Issue',
      body: 'There was an issue with your claim: $reason. Please contact support.',
      data: {'type': 'claim_rejected', 'claim_id': claimId},
    );
  }

  // ── Check if user already claimed ────────────────────────────────────────
  Future<bool> hasUserClaimed(String userId) async {
    final result = await _supabase
        .from('winner_claims')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();
    return result != null;
  }

  // ── Get all pending claims — realtime stream (admin) ──────────────────────
  Stream<List<Map<String, dynamic>>> getPendingClaimsStream() {
    return _supabase
        .from('winner_claims')
        .stream(primaryKey: ['id'])
        .eq('status', 'pending')
        .order('rank', ascending: true)
        .map((rows) => rows.cast<Map<String, dynamic>>());
  }

  // ── Get all claims — realtime stream (admin) ──────────────────────────────
  Stream<List<Map<String, dynamic>>> getAllClaimsStream() {
    return _supabase
        .from('winner_claims')
        .stream(primaryKey: ['id'])
        .order('submitted_at', ascending: false)
        .map((rows) => rows.cast<Map<String, dynamic>>());
  }

  // ── Get paid claims stream (admin) ────────────────────────────────────────
  Stream<List<Map<String, dynamic>>> getPaidClaimsStream() {
    return _supabase
        .from('winner_claims')
        .stream(primaryKey: ['id'])
        .eq('status', 'paid')
        .order('paid_at', ascending: false)
        .map((rows) => rows.cast<Map<String, dynamic>>());
  }

  // ── Get unread admin alert count — realtime ───────────────────────────────
  Stream<int> getAdminAlertCountStream() {
    return _supabase
        .from('admin_alerts')
        .stream(primaryKey: ['id'])
        .eq('read', false)
        .map((rows) => rows.length);
  }

  // ── Mark all admin alerts as read ────────────────────────────────────────
  Future<void> markAdminAlertsRead() async {
    await _supabase
        .from('admin_alerts')
        .update({'read': true})
        .eq('read', false);
  }
}