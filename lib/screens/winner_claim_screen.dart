import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/winner_submission_service.dart';

class WinnerClaimScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final int rank;
  final int score;
  final double prizeAmount;
  final bool isPremium;

  const WinnerClaimScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.rank,
    required this.score,
    required this.prizeAmount,
    required this.isPremium,
  });

  @override
  State<WinnerClaimScreen> createState() => _WinnerClaimScreenState();
}

class _WinnerClaimScreenState extends State<WinnerClaimScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _accountNumberCtrl = TextEditingController();
  final _accountNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String get _rewardType => widget.isPremium ? 'money' : 'data';
  String? _selectedBank;
  String? _selectedNetwork;
  bool _isSubmitting = false;
  bool _submitted = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  static const List<String> _banks = [
    '044', // Access Bank code example - using actual names for display, codes for payload
    'Access Bank', 'First Bank of Nigeria', 'Guaranty Trust Bank (GTB)',
    'Zenith Bank', 'United Bank for Africa (UBA)', 'Fidelity Bank',
    'Sterling Bank', 'Union Bank', 'Wema Bank', 'Opay', 'Palmpay',
    'Moniepoint', 'Kuda Bank', 'Carbon', 'VFD Microfinance Bank', 'Other',
  ];

  static const List<String> _networks = [
    'MTN_DATA', 'AIRTEL_DATA', 'GLO_DATA', '9MOBILE_DATA'
  ];

  static const Map<int, Color> _rankColors = {
    1: Color(0xFFFFD700),
    2: Color(0xFFC0C0C0),
    3: Color(0xFFCD7F32),
    4: Color(0xFF4CAF50),
    5: Color(0xFF2196F3),
  };

  static const Map<int, String> _rankEmojis = {
    1: '🥇', 2: '🥈', 3: '🥉', 4: '🏅', 5: '🎖️',
  };

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _accountNumberCtrl.dispose();
    _accountNameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Additional validation
    if (_rewardType == 'money' && _selectedBank == null) {
      _showError('Please select a bank');
      return;
    }
    if (_rewardType == 'data' && _selectedNetwork == null) {
      _showError('Please select a network provider');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await WinnerSubmissionService.instance.submitClaim(
        userId: widget.userId,
        userName: widget.userName,
        rank: widget.rank,
        score: widget.score,
        prizeAmount: widget.prizeAmount,
        rewardType: _rewardType,
        bankName: _rewardType == 'money' ? _selectedBank! : '',
        accountNumber: _rewardType == 'money' ? _accountNumberCtrl.text.trim() : '',
        accountName: _rewardType == 'money' ? _accountNameCtrl.text.trim() : '',
        phoneNumber: _phoneCtrl.text.trim(),
        networkProvider: _rewardType == 'data' ? _selectedNetwork! : '',
      );
      if (mounted) setState(() { _submitted = true; _isSubmitting = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError(e.toString().replaceAll('Exception: ', ''));
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.error_outline, color: Colors.white),
        const SizedBox(width: 10),
        Expanded(child: Text(msg)),
      ]),
      backgroundColor: Colors.red.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final rankColor = _rankColors[widget.rank] ?? Colors.blue;
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
        title: const Text('🏆 Claim Your Prize',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SlideTransition(
          position: _slideAnim,
          child: _submitted ? _buildSuccess(rankColor) : _buildForm(rankColor),
        ),
      ),
    );
  }

  // ── Success screen ────────────────────────────────────────────────────────
  Widget _buildSuccess(Color rankColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated checkmark circle
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: rankColor.withOpacity(0.12),
                border: Border.all(color: rankColor, width: 3),
              ),
              child: const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 72),
            ),
            const SizedBox(height: 28),
            const Text('Claim Submitted! 🎉',
                style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(
              'Your payment details have been sent to the admin.\n'
              'Your prize of ₦${widget.prizeAmount.toStringAsFixed(0)} will arrive within 24–48 hours.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60, fontSize: 15, height: 1.6),
            ),
            const SizedBox(height: 28),
            // Summary card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: rankColor.withOpacity(0.35), width: 1.5),
              ),
              child: Column(
                children: [
                  _summaryRow('Rank', '${_rankEmojis[widget.rank]} #${widget.rank}', rankColor),
                  _divider(),
                  _summaryRow('Score', '${widget.score} pts', Colors.white),
                  _divider(),
                  _summaryRow('Prize', '₦${widget.prizeAmount.toStringAsFixed(0)}', Colors.greenAccent),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: rankColor,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Back to Home',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Form ──────────────────────────────────────────────────────────────────
  Widget _buildForm(Color rankColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWinnerBanner(rankColor),
            const SizedBox(height: 28),

            // ── Section: Payment Details ──
            const Text('Payment Details',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
              widget.isPremium 
                  ? 'Premium winners receive cash rewards via Bank Transfer.'
                  : 'Free tier winners receive Data (1GB Max).',
              style: const TextStyle(color: Colors.white54, fontSize: 14),
            ),
            const SizedBox(height: 24),

            if (widget.isPremium) ...[
              // Bank
              _label('Bank Name'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedBank,
                dropdownColor: const Color(0xFF1A1A2E),
                style: const TextStyle(color: Colors.white),
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
                decoration: _inputDeco('Select your bank'),
                items: _banks.map((b) => DropdownMenuItem(
                  value: b,
                  child: Text(b, style: const TextStyle(color: Colors.white, fontSize: 14)),
                )).toList(),
                onChanged: (v) => setState(() => _selectedBank = v),
                validator: (v) => v == null ? 'Please select a bank' : null,
              ),
              const SizedBox(height: 18),

              // Account Number
              _label('Account Number'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _accountNumberCtrl,
                keyboardType: TextInputType.number,
                maxLength: 10,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(color: Colors.white, fontSize: 20, letterSpacing: 3, fontWeight: FontWeight.bold),
                decoration: _inputDeco('0000000000'),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Account number is required';
                  if (v.length != 10) return 'Must be exactly 10 digits';
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Account Name
              _label('Account Name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _accountNameCtrl,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Full name on account'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Account name is required';
                  if (v.trim().split(' ').length < 2) return 'Enter your full name';
                  return null;
                },
              ),
              const SizedBox(height: 18),
            ] else ...[
              // Network Provider
              _label('Network Provider'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedNetwork,
                dropdownColor: const Color(0xFF1A1A2E),
                style: const TextStyle(color: Colors.white),
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
                decoration: _inputDeco('Select your network'),
                items: _networks.map((n) => DropdownMenuItem(
                  value: n,
                  child: Text(n.replaceAll('_DATA', ''), style: const TextStyle(color: Colors.white, fontSize: 14)),
                )).toList(),
                onChanged: (v) => setState(() => _selectedNetwork = v),
                validator: (v) => v == null ? 'Please select a network' : null,
              ),
              const SizedBox(height: 18),
            ],

            // Phone
            _label('Phone Number'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              maxLength: 11,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('08012345678'),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Phone number is required';
                if (v.length < 10 || v.length > 11) return 'Enter a valid Nigerian phone number';
                return null;
              },
            ),
            const SizedBox(height: 8),

            // Warning box
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.withOpacity(0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Double-check your details before submitting. '
                      'Wrong details may delay or prevent your payment. '
                      'You can only submit once.',
                      style: TextStyle(color: Colors.amber.shade200, fontSize: 13, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Submit button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: rankColor,
                  foregroundColor: Colors.black,
                  disabledBackgroundColor: rankColor.withOpacity(0.35),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 24, width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.black),
                      )
                    : const Text('Submit Claim',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Winner banner ─────────────────────────────────────────────────────────
  Widget _buildWinnerBanner(Color rankColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [rankColor.withOpacity(0.18), rankColor.withOpacity(0.04)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: rankColor.withOpacity(0.45), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: rankColor.withOpacity(0.15),
              border: Border.all(color: rankColor, width: 2.5),
            ),
            child: Center(
              child: Text(_rankEmojis[widget.rank] ?? '🏅',
                  style: const TextStyle(fontSize: 30)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Congratulations, ${widget.userName}!',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text('Rank #${widget.rank} · ${widget.score} points',
                    style: const TextStyle(color: Colors.white54, fontSize: 13)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.withOpacity(0.4)),
                  ),
                  child: Text(
                    widget.isPremium 
                       ? '💰 Prize: ₦${widget.prizeAmount.toStringAsFixed(0)}'
                       : '📶 Prize: Data (Max 1GB)',
                    style: const TextStyle(
                        color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  Widget _label(String text) => Text(text,
      style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600));

  InputDecoration _inputDeco(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: const Color(0xFF1A1A2E),
        counterStyle: const TextStyle(color: Colors.white24),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF2A2A3E))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF2A2A3E))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.redAccent)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.redAccent, width: 2)),
        errorStyle: const TextStyle(color: Colors.redAccent),
      );

  Widget _summaryRow(String label, String value, Color valueColor) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.white54, fontSize: 14)),
            Text(value,
                style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
      );

  Widget _divider() => Divider(color: Colors.white.withOpacity(0.08), height: 1);
}