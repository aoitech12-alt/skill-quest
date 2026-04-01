import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/courses.dart';
import '../providers/providers.dart';
import '../utils/theme.dart';
import '../widgets/paystack_webview.dart';
import 'quiz_screen.dart';

// ── PAYSTACK CONFIG ───────────────
const _paystackPublicKey  = 'pk_live_d1d365d7328424b38bc677518b4eb378001a70a7'; // ← replace with your Paystack public key
const _premiumAmountKobo  = 50000; // ₦500 in kobo
const _callbackUrl        = 'https://yourapp.com/payment/callback'; // ← replace

class LevelSelectScreen extends ConsumerStatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  ConsumerState<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends ConsumerState<LevelSelectScreen> {
  bool _isPayingForLevel = false;
  LevelData? _pendingLevel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final name = ref.read(nameProvider);
      if (name.isNotEmpty && ref.read(playerProvider) == null) {
        ref.read(playerProvider.notifier).load(name);
      }
    });
  }

  Future<void> _startPayment(LevelData level) async {
    final profile = ref.read(playerProvider);

    if (profile?.email == null || profile!.email!.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Please add your email in Profile before paying.',
              style: GoogleFonts.poppins(color: Colors.white)),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
      return;
    }

    setState(() {
      _isPayingForLevel = true;
      _pendingLevel = level;
    });

    final reference = 'SQ_LVL_${profile.name}_${DateTime.now().millisecondsSinceEpoch}';
    final email     = profile.email!;

    // Build Paystack inline payment HTML
    final html = buildPaystackHtml(
      email:     email,
      reference: reference,
      amount:    _premiumAmountKobo,
      publicKey: _paystackPublicKey,
      callback:  _callbackUrl,
    );

    setState(() => _isPayingForLevel = false);

    if (!mounted) return;

    // Open WebView with Paystack inline
    final result = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (_) => PaystackWebView(html: html, reference: reference),
      ),
    );

    if (result == 'success') {
      // ── Verify with Supabase Edge Function ────────────────────────────────
      final verified = await _verifyPayment(reference);

      if (verified) {
        await ref.read(playerProvider.notifier).upgradeToPremium();
        if (mounted && _pendingLevel != null) {
          _launchLevel(_pendingLevel!);
        }
      } else {
        setState(() => _pendingLevel = null);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Payment could not be verified. Contact support.',
                style: GoogleFonts.poppins(color: Colors.white)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ));
        }
      }
    } else if (result == 'cancelled') {
        setState(() => _pendingLevel = null);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Payment cancelled or failed. Try again.',
                style: GoogleFonts.poppins(color: Colors.white)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ));
        }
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

  void _launchLevel(LevelData level) {
    ref.read(selectedLevelProvider.notifier).state = level;
    ref.read(quizAnswersProvider.notifier).reset();
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const QuizScreen()));
  }

  void _onLevelTap(LevelData level, bool locked) {
    if (locked) {
      _showPaymentConfirmDialog(level);
    } else {
      _launchLevel(level);
    }
  }

  void _showPaymentConfirmDialog(LevelData level) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.35),
                      blurRadius: 20)],
                ),
                child: const Center(
                    child: Text('👑', style: TextStyle(fontSize: 36))),
              ),
              const SizedBox(height: 16),
              Text('Premium Level ${level.level}',
                  style: GoogleFonts.poppins(
                      fontSize: 20, fontWeight: FontWeight.w800,
                      color: Colors.white)),
              const SizedBox(height: 8),
              Text(
                '${level.label} level requires Premium.\nUnlock all Levels 3–5 across every course for just ₦500/month.',
                style: GoogleFonts.poppins(
                    fontSize: 13, color: Colors.white60, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              _bullet('🔓', 'Unlock Levels 3, 4 & 5 in all 6 courses'),
              _bullet('💰', 'Compete for cash prizes up to ₦5,000'),
              _bullet('⚡', 'Earn 1.5× XP on every quiz'),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  _startPayment(level);
                },
                child: Container(
                  width: double.infinity, height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                        blurRadius: 14, offset: const Offset(0, 5))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('👑', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Text('Pay ₦500 to Unlock',
                          style: GoogleFonts.poppins(
                              fontSize: 15, fontWeight: FontWeight.w800,
                              color: Colors.black)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.lock_rounded, color: Colors.white24, size: 12),
                const SizedBox(width: 4),
                Text('Secured by Paystack',
                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.white30)),
              ]),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Maybe Later',
                    style: GoogleFonts.poppins(
                        color: Colors.white38, fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bullet(String emoji, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 10),
        Expanded(child: Text(text,
            style: GoogleFonts.poppins(
                fontSize: 12, color: Colors.white70,
                fontWeight: FontWeight.w500))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final course    = ref.watch(selectedCourseProvider)!;
    final profile   = ref.watch(playerProvider);
    final isPremium = profile?.isPremium ?? false;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 16),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(course.name, style: GoogleFonts.poppins(
                            fontSize: 20, fontWeight: FontWeight.w800,
                            color: Colors.white)),
                        Text('Choose your level', style: GoogleFonts.poppins(
                            fontSize: 12, color: Colors.white38)),
                      ],
                    )),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: course.gradient),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(course.icon, color: Colors.white, size: 22),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Wrap(spacing: 8, runSpacing: 6, children: const [
                    _TagPill(label: '🔓 Levels 1–2 Free', color: Color(0xFF69FF80)),
                    _TagPill(label: '👑 Levels 3–5 Premium', color: Color(0xFFFFD700)),
                  ]),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                    itemCount: course.levels.length,
                    itemBuilder: (context, i) {
                      final level  = course.levels[i];
                      final locked = level.isPremium && !isPremium;
                      return _LevelCard(
                        level: level,
                        locked: locked,
                        onTap: () => _onLevelTap(level, locked),
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_isPayingForLevel)
              Container(
                color: Colors.black.withValues(alpha: 0.6),
                child: Center(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                        color: Color(0xFFFFD700), strokeWidth: 3),
                    const SizedBox(height: 16),
                    Text('Opening payment...', style: GoogleFonts.poppins(
                        color: Colors.white70, fontSize: 14)),
                  ],
                )),
              ),
          ],
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  final String label;
  final Color color;
  const _TagPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(label, style: GoogleFonts.poppins(
          fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class _LevelCard extends StatelessWidget {
  final LevelData level;
  final bool locked;
  final VoidCallback onTap;

  const _LevelCard({
    required this.level,
    required this.locked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = level.color;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: locked
                ? Colors.white.withValues(alpha: 0.06)
                : c.withValues(alpha: 0.35),
            width: 1.5,
          ),
          boxShadow: locked ? [] : [
            BoxShadow(color: c.withValues(alpha: 0.12),
                blurRadius: 16, offset: const Offset(0, 4)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: locked ? null : LinearGradient(
                  colors: [c.withValues(alpha: 0.3), c.withValues(alpha: 0.1)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                color: locked ? Colors.white.withValues(alpha: 0.05) : null,
                border: Border.all(
                    color: locked ? Colors.white12 : c.withValues(alpha: 0.4)),
              ),
              child: Center(child: Text(locked ? '🔒' : level.emoji,
                  style: const TextStyle(fontSize: 20))),
            ),
            const SizedBox(width: 16),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6, runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Level ${level.level}', style: GoogleFonts.poppins(
                        fontSize: 16, fontWeight: FontWeight.w800,
                        color: locked ? Colors.white38 : Colors.white)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: locked
                            ? Colors.white.withValues(alpha: 0.05)
                            : c.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: locked ? Colors.white12 : c.withValues(alpha: 0.4)),
                      ),
                      child: Text(level.label, style: GoogleFonts.poppins(
                          fontSize: 10, fontWeight: FontWeight.w700,
                          color: locked ? Colors.white24 : c)),
                    ),
                    if (level.isPremium)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: locked ? null : const LinearGradient(
                              colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                          color: locked
                              ? Colors.white.withValues(alpha: 0.05)
                              : null,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('👑 PRO', style: GoogleFonts.poppins(
                            fontSize: 9, fontWeight: FontWeight.w800,
                            color: locked ? Colors.white24 : Colors.black)),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text('${level.questions.length} questions · 30s per question',
                    style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: locked ? Colors.white24 : Colors.white54)),
                if (locked)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Tap to unlock with Paystack',
                        style: GoogleFonts.poppins(
                            fontSize: 11, color: const Color(0xFFFFD700),
                            fontWeight: FontWeight.w600)),
                  ),
              ],
            )),
            Icon(
              locked ? Icons.lock_rounded : Icons.arrow_forward_ios_rounded,
              color: locked ? const Color(0xFFFFD700) : c,
              size: locked ? 22 : 16,
            ),
          ]),
        ),
      ),
    );
  }
}