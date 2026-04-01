import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/providers.dart';
import '../models/player.dart';
import '../utils/theme.dart';
import '../widgets/paystack_webview.dart';

// ── PAYSTACK CONFIG ──────────────────────────────────────────────────────────
const _paystackPublicKey  = 'pk_live_d1d365d7328424b38bc677518b4eb378001a70a7'; // ← replace with your Paystack public key
const _premiumAmountKobo  = 50000; // ₦500 in kobo
const _callbackUrl        = 'https://yourapp.com/payment/callback'; // ← replace

class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  bool _isLoading   = false;
  bool _isPayingOut = false;

  // ── SUBSCRIBE: open Paystack inline payment ───────────────────────────────
  Future<void> _startPayment() async {
    final profile = ref.read(playerProvider);
    if (profile == null) return;

    if (profile.email == null || profile.email!.isEmpty) {
      _showSnack('Please add your email in Profile before paying.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final reference = 'SQ_${profile.name}_${DateTime.now().millisecondsSinceEpoch}';
    final email     = profile.email!;

    // Build Paystack inline payment HTML
    final html = buildPaystackHtml(
      email:     email,
      reference: reference,
      amount:    _premiumAmountKobo,
      publicKey: _paystackPublicKey,
      callback:  _callbackUrl,
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    // Open WebView with Paystack inline
    final result = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (_) => PaystackWebView(html: html, reference: reference),
      ),
    );

    if (result == 'success') {
      final verified = await _verifyPayment(reference);
      if (verified) {
        await ref.read(playerProvider.notifier).upgradeToPremium();
        if (mounted) _showSuccessDialog();
      } else {
        if (mounted) {
          _showSnack('Payment could not be verified. Contact support.', isError: true);
        }
      }
    } else if (result == 'cancelled') {
      if (mounted) _showSnack('Payment cancelled.', isError: true);
    }
  }

  // ── Verify payment via Supabase Edge Function ─────────────────────────────
  Future<bool> _verifyPayment(String reference) async {
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'verify-payment',
        body: {'reference': reference},
      );
      return response.data['verified'] == true;
    } catch (e) {
      return false;
    }
  }

  // ── PAYOUT: winner requests prize withdrawal ──────────────────────────────
  Future<void> _requestPayout() async {
    final profile = ref.read(playerProvider);
    if (profile == null) return;
    await _showPayoutForm(profile);
  }

  Future<void> _showPayoutForm(PlayerProfile profile) async {
    final bankCtrl    = TextEditingController();
    final accountCtrl = TextEditingController();
    final nameCtrl    = TextEditingController(text: profile.name);
    final formKey     = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Text('🏦', style: TextStyle(fontSize: 24)),
                    const SizedBox(width: 10),
                    Text('Request Payout',
                        style: GoogleFonts.poppins(
                            fontSize: 18, fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ]),
                  const SizedBox(height: 6),
                  Text('Enter your bank details to receive your prize',
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: Colors.white38)),
                  const SizedBox(height: 20),
                  _formField(nameCtrl, 'Full Name', Icons.person_rounded),
                  const SizedBox(height: 12),
                  _formField(bankCtrl, 'Bank Name', Icons.account_balance_rounded),
                  const SizedBox(height: 12),
                  _formField(
                    accountCtrl, 'Account Number', Icons.numbers_rounded,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.trim().length < 10) {
                        return 'Enter a valid 10-digit account number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD700).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0xFFFFD700).withOpacity(0.2)),
                    ),
                    child: Row(children: [
                      const Text('⚠️', style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(
                        'Payouts are processed within 3–5 business days after verification.',
                        style: GoogleFonts.poppins(
                            fontSize: 11, color: Colors.white54, height: 1.4),
                      )),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Cancel',
                            style: GoogleFonts.poppins(color: Colors.white38)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        onTap: () async {
                          if (!formKey.currentState!.validate()) return;
                          Navigator.pop(context);
                          await _submitPayout(
                            name:    nameCtrl.text.trim(),
                            bank:    bankCtrl.text.trim(),
                            account: accountCtrl.text.trim(),
                            profile: profile,
                          );
                        },
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(child: Text('Submit Request',
                              style: GoogleFonts.poppins(
                                  fontSize: 14, fontWeight: FontWeight.w800,
                                  color: Colors.black))),
                        ),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitPayout({
    required String name,
    required String bank,
    required String account,
    required PlayerProfile profile,
  }) async {
    setState(() => _isPayingOut = true);

    try {
      // Save payout request to Supabase
      await Supabase.instance.client.from('winner_claims').insert({
        'user_id':        Supabase.instance.client.auth.currentUser?.id ?? '',
        'user_name':      name,
        'bank_name':      bank,
        'account_number': account,
        'account_name':   name,
        'phone_number':   '',
        'status':         'pending',
        'prize_amount':   0,
        'rank':           0,
        'score':          profile.xp,
        'submitted_at':   DateTime.now().toIso8601String(),
      });
    } catch (_) {}

    setState(() => _isPayingOut = false);

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              const Text('✅', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text('Request Submitted!',
                  style: GoogleFonts.poppins(
                      fontSize: 18, fontWeight: FontWeight.w800,
                      color: Colors.white)),
              const SizedBox(height: 8),
              Text(
                'Your payout request has been received.\n'
                'We\'ll transfer to $bank within 3–5 business days.',
                style: GoogleFonts.poppins(
                    fontSize: 13, color: Colors.white60, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: double.infinity, height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppTheme.primary, Color(0xFF9C27B0)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: Text('Done',
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontWeight: FontWeight.w700))),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _formField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 13),
        prefixIcon: Icon(icon, color: AppTheme.primary, size: 20),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primary),
        ),
      ),
      validator: validator ??
          (v) {
            if (v == null || v.trim().isEmpty) return 'This field is required';
            return null;
          },
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFFFFD700).withOpacity(0.4),
                      blurRadius: 20)
                ],
              ),
              child: const Center(
                  child: Text('👑', style: TextStyle(fontSize: 40))),
            ),
            const SizedBox(height: 16),
            Text('Welcome to Premium!',
                style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFFD700))),
            const SizedBox(height: 8),
            Text('Levels 3–5 are now unlocked across all 6 courses!',
                style: GoogleFonts.poppins(
                    fontSize: 13, color: Colors.white60, height: 1.5),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            _successRow('🔓', 'Levels 3, 4 & 5 unlocked'),
            _successRow('⚡', '1.5× XP on every quiz'),
            _successRow('💰', 'Compete for cash prizes up to ₦5,000'),
            _successRow('👑', 'Crown badge on leaderboard'),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: Container(
                width: double.infinity, height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                    child: Text('Start Playing! 🚀',
                        style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.black))),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _successRow(String emoji, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 10),
        Text(text,
            style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.white70,
                fontWeight: FontWeight.w500)),
      ]),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(color: Colors.white)),
      backgroundColor: isError ? Colors.redAccent : Colors.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final profile   = ref.watch(playerProvider);
    final isPremium = profile?.isPremium ?? false;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(context),
              _buildHeroBanner(isPremium),
              if (isPremium) ...[
                _buildAlreadyPremium(context, profile),
                _buildPayoutSection(profile),
              ] else ...[
                _buildLevelPreview(),
                _buildPrizeComparison(),
                _buildFeatureList(),
                _buildSubscribeButton(),
              ],
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 16),
          ),
        ),
        const SizedBox(width: 14),
        Text('Premium',
            style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Text('👑', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
            Text('PRO',
                style: GoogleFonts.poppins(
                    color: Colors.black,
                    fontSize: 11,
                    fontWeight: FontWeight.w800)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildHeroBanner(bool isPremium) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2D1B69), Color(0xFF1A0A3C), Color(0xFF0D1F3C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: const Color(0xFFFFD700).withOpacity(0.4), width: 1.5),
      ),
      child: Column(children: [
        Container(
          width: 72, height: 72,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
            shape: BoxShape.circle,
          ),
          child: const Center(
              child: Text('👑', style: TextStyle(fontSize: 36))),
        ),
        const SizedBox(height: 16),
        Text('SkillQuest Premium',
            style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white)),
        const SizedBox(height: 6),
        Text(
          isPremium
              ? 'You\'re on the Premium Leaderboard!'
              : 'Unlock Levels 3–5. Earn more. Win cash.',
          style: GoogleFonts.poppins(
              fontSize: 13, color: Colors.white60, height: 1.5),
          textAlign: TextAlign.center,
        ),
        if (!isPremium) ...[
          const SizedBox(height: 16),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text('₦500 / month',
                style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.black)),
          ),
        ],
      ]),
    );
  }

  Widget _buildLevelPreview() {
    final levels = [
      ('🔥', '3', 'Advanced', const Color(0xFFFFD700)),
      ('💎', '4', 'Expert',   const Color(0xFFFF8C00)),
      ('👑', '5', 'Master',   const Color(0xFFFF4444)),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🔒 Locked Levels — Unlock with Premium',
              style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 14),
          Row(
              children: levels
                  .map((l) => Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: l.$4.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: l.$4.withOpacity(0.3)),
                          ),
                          child: Column(children: [
                            Text(l.$1,
                                style: const TextStyle(fontSize: 24)),
                            const SizedBox(height: 6),
                            Text('Lv.${l.$2}',
                                style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: l.$4)),
                            Text(l.$3,
                                style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    color: Colors.white38)),
                          ]),
                        ),
                      ))
                  .toList()),
          const SizedBox(height: 12),
          Text('Available in all 6 courses · 10 questions each',
              style:
                  GoogleFonts.poppins(fontSize: 11, color: Colors.white38),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildAlreadyPremium(BuildContext context, PlayerProfile? profile) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD700).withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFFFFD700).withOpacity(0.3)),
      ),
      child: Column(children: [
        const Text('✅', style: TextStyle(fontSize: 40)),
        const SizedBox(height: 12),
        Text('You\'re Premium!',
            style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFFFFD700))),
        const SizedBox(height: 8),
        Text('Levels 3–5 are unlocked. You\'re earning 1.5× XP.',
            style: GoogleFonts.poppins(
                fontSize: 13, color: Colors.white60, height: 1.5),
            textAlign: TextAlign.center),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppTheme.primary, Color(0xFF9C27B0)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text('Back to Quiz',
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15)),
          ),
        ),
      ]),
    );
  }

  Widget _buildPayoutSection(PlayerProfile? profile) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('💰', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Text('Prize Payout',
                style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ]),
          const SizedBox(height: 8),
          Text(
            'If you\'re in the leaderboard Top 5, request your cash prize below. '
            'Provide your bank details and we\'ll transfer within 3–5 business days.',
            style: GoogleFonts.poppins(
                fontSize: 12, color: Colors.white54, height: 1.5),
          ),
          const SizedBox(height: 16),
          _payoutTier('🥇', '1st Place', '₦5,000'),
          _payoutTier('🥈', '2nd Place', '₦3,000'),
          _payoutTier('🥉', '3rd Place', '₦1,500'),
          _payoutTier('🎁', '4th Place', '₦1,000'),
          _payoutTier('🎁', '5th Place', '₦500'),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _isPayingOut ? null : _requestPayout,
            child: Container(
              width: double.infinity, height: 52,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isPayingOut
                      ? [Colors.grey.shade700, Colors.grey.shade600]
                      : [const Color(0xFFFFD700), const Color(0xFFFF8C00)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: _isPayingOut
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: Colors.black, strokeWidth: 2))
                  : Center(
                      child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                        const Text('🏦', style: TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        Text('Request My Prize',
                            style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.black)),
                      ])),
            ),
          ),
        ],
      ),
    );
  }

  Widget _payoutTier(String emoji, String place, String amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 10),
        Expanded(
            child: Text(place,
                style: GoogleFonts.poppins(
                    fontSize: 13, color: Colors.white70))),
        Text(amount,
            style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFFFD700))),
      ]),
    );
  }

  Widget _buildPrizeComparison() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🏆 Monthly Leaderboard Prizes',
              style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 16),
          Row(children: [
            const SizedBox(width: 36),
            Expanded(
                child: Text('Free',
                    style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.white38,
                        fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center)),
            Expanded(
                child: Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('👑 Premium',
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.black,
                      fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center),
            )),
          ]),
          const SizedBox(height: 10),
          _prizeRow('🥇', '1GB',   'Data', '₦5,000', 'Cash'),
          _prizeRow('🥈', '500MB', 'Data', '₦3,000', 'Cash'),
          _prizeRow('🥉', '250MB', 'Data', '₦1,500', 'Cash'),
          _prizeRow('🎁', '150MB', 'Data', '₦1,000', 'Cash'),
          _prizeRow('🎁', '100MB', 'Data', '₦500',   'Cash'),
        ],
      ),
    );
  }

  Widget _prizeRow(
      String e, String fa, String fl, String pa, String pl) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        SizedBox(
            width: 36,
            child: Text(e,
                style: const TextStyle(fontSize: 20),
                textAlign: TextAlign.center)),
        Expanded(
            child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(children: [
            Text(fa,
                style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white60)),
            Text(fl,
                style: GoogleFonts.poppins(
                    fontSize: 10, color: Colors.white30)),
          ]),
        )),
        Expanded(
            child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFFFD700).withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: const Color(0xFFFFD700).withOpacity(0.2)),
          ),
          child: Column(children: [
            Text(pa,
                style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFFD700))),
            Text(pl,
                style: GoogleFonts.poppins(
                    fontSize: 10, color: Colors.white38)),
          ]),
        )),
      ]),
    );
  }

  Widget _buildFeatureList() {
    final features = [
      ('🔓', 'Unlock Levels 3, 4 & 5',
          'Advanced, Expert & Master in all 6 courses'),
      ('💰', 'Cash Prizes', 'Win up to ₦5,000 cash every month'),
      ('⚡', '1.5× XP Boost', 'Earn 50% more XP on every quiz'),
      ('🏦', 'Prize Payouts', 'Request winnings directly to your bank'),
      ('👑', 'Premium Badge', 'Gold crown on your profile & leaderboard'),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What you get',
              style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 14),
          ...features.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                        child: Text(f.$1,
                            style: const TextStyle(fontSize: 20))),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.$2,
                          style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      Text(f.$3,
                          style: GoogleFonts.poppins(
                              fontSize: 11, color: Colors.white38)),
                    ],
                  )),
                  const Icon(Icons.check_circle_rounded,
                      color: Colors.greenAccent, size: 18),
                ]),
              )),
        ],
      ),
    );
  }

  Widget _buildSubscribeButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Column(children: [
        GestureDetector(
          onTap: _isLoading ? null : _startPayment,
          child: Container(
            width: double.infinity, height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _isLoading
                    ? [Colors.grey.shade700, Colors.grey.shade600]
                    : [const Color(0xFFFFD700), const Color(0xFFFF8C00)],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: _isLoading
                  ? []
                  : [
                      BoxShadow(
                          color: const Color(0xFFFFD700).withOpacity(0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 8)),
                    ],
            ),
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Colors.black, strokeWidth: 2.5))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                        const Text('👑', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Text('Unlock Premium — ₦500/month',
                            style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.black)),
                      ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.lock_rounded, color: Colors.white24, size: 13),
          const SizedBox(width: 4),
          Text('Secured by Paystack · Cancel anytime',
              style:
                  GoogleFonts.poppins(fontSize: 11, color: Colors.white30)),
        ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _cardChip('Visa'),
          const SizedBox(width: 8),
          _cardChip('Mastercard'),
          const SizedBox(width: 8),
          _cardChip('Verve'),
          const SizedBox(width: 8),
          _cardChip('USSD'),
        ]),
      ]),
    );
  }

  Widget _cardChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Text(label,
          style: GoogleFonts.poppins(
              fontSize: 10,
              color: Colors.white38,
              fontWeight: FontWeight.w600)),
    );
  }
}