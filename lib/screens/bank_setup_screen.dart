import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/theme.dart';

class BankSetupScreen extends StatefulWidget {
  const BankSetupScreen({super.key});

  @override
  State<BankSetupScreen> createState() => _BankSetupScreenState();
}

class _BankSetupScreenState extends State<BankSetupScreen> {
  final _accountNumberController = TextEditingController();
  final _accountNameController = TextEditingController();
  String? _selectedBankCode;
  bool _isLoading = false;
  bool _isVerifying = false;

  final List<Map<String, String>> _banks = [
    {'name': 'Access Bank', 'code': '044'},
    {'name': 'GTBank', 'code': '058'},
    {'name': 'First Bank', 'code': '011'},
    {'name': 'Zenith Bank', 'code': '057'},
    {'name': 'UBA', 'code': '033'},
    {'name': 'Kuda Bank', 'code': '090267'},
    {'name': 'OPay', 'code': '100004'},
    {'name': 'Palmpay', 'code': '100033'},
    {'name': 'Moniepoint', 'code': '50515'},
    {'name': 'Sterling Bank', 'code': '232'},
    {'name': 'Wema Bank', 'code': '035'},
    {'name': 'Stanbic IBTC', 'code': '221'},
  ];

  @override
  void dispose() {
    _accountNumberController.dispose();
    _accountNameController.dispose();
    super.dispose();
  }

  Future<void> _verifyAccount() async {
    if (_accountNumberController.text.length != 10 ||
        _selectedBankCode == null) return;

    setState(() => _isVerifying = true);

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'verify_bank_account',
        body: {
          'account_number': _accountNumberController.text,
          'bank_code': _selectedBankCode,
        },
      );

      if (!mounted) return; // ✅ mounted check after async gap

      final accountName = response.data['account_name'];
      if (accountName != null) {
        _accountNameController.text = accountName;
      }
    } catch (e) {
      if (!mounted) return; // ✅ mounted check after async gap
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not verify account. Enter name manually.',
              style: GoogleFonts.poppins()),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _saveAndContinue() async {
    if (_selectedBankCode == null ||
        _accountNumberController.text.isEmpty ||
        _accountNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Please fill all fields', style: GoogleFonts.poppins()),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userId =
          Supabase.instance.client.auth.currentUser!.id;

      await Supabase.instance.client.from('user_bank_accounts').insert({
        'user_id': userId,
        'account_number': _accountNumberController.text.trim(),
        'bank_code': _selectedBankCode,
        'account_name': _accountNameController.text.trim(),
      });

      if (!mounted) return; // ✅ mounted check after async gap

      // Replace this screen and go to home
      Navigator.of(context).pushReplacementNamed('/home');
    } catch (e) {
      if (!mounted) return; // ✅ mounted check after async gap
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving details: $e',
              style: GoogleFonts.poppins()),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final name = user?.userMetadata?['full_name']?.toString().split(' ').first
            ?.toString() ??
        'there';

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),

              // ── Logo ──────────────────────────────────────────────────────
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.accent]),
                  borderRadius: BorderRadius.circular(14),
                ),
                child:
                    const Center(child: Text('⚡', style: TextStyle(fontSize: 24))),
              ),
              const SizedBox(height: 20),

              // ── Greeting ──────────────────────────────────────────────────
              Text(
                'Hi $name 👋',
                style: GoogleFonts.poppins(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Add your bank account so we can send\nyour winnings automatically.',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.white54,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),

              // ── Bank dropdown ─────────────────────────────────────────────
              Text('Bank',
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white54,
                      letterSpacing: 0.5)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  dropdownColor: const Color(0xFF1A1A2E),
                  style: GoogleFonts.poppins(
                      fontSize: 14, color: Colors.white),
                  hint: Text('Select your bank',
                      style: GoogleFonts.poppins(
                          fontSize: 14, color: Colors.white38)),
                  value: _selectedBankCode,
                  items: _banks.map((bank) {
                    return DropdownMenuItem(
                      value: bank['code'],
                      child: Text(bank['name']!,
                          style: GoogleFonts.poppins(
                              fontSize: 14, color: Colors.white)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => _selectedBankCode = value);
                    _verifyAccount();
                  },
                ),
              ),
              const SizedBox(height: 16),

              // ── Account number ────────────────────────────────────────────
              Text('Account Number',
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white54,
                      letterSpacing: 0.5)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: TextFormField(
                  controller: _accountNumberController,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  style: GoogleFonts.poppins(
                      fontSize: 14, color: Colors.white),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    counterText: '',
                    hintText: '0123456789',
                    hintStyle: GoogleFonts.poppins(
                        fontSize: 14, color: Colors.white24),
                    suffixIcon: _isVerifying
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.primary),
                            ),
                          )
                        : null,
                  ),
                  onChanged: (val) {
                    if (val.length == 10) _verifyAccount();
                  },
                ),
              ),
              const SizedBox(height: 16),

              // ── Account name (auto-filled) ────────────────────────────────
              Text('Account Name',
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white54,
                      letterSpacing: 0.5)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: TextFormField(
                  controller: _accountNameController,
                  style: GoogleFonts.poppins(
                      fontSize: 14, color: Colors.white),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    hintText: 'Auto-filled after verification',
                    hintStyle: GoogleFonts.poppins(
                        fontSize: 14, color: Colors.white24),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '✓ Account name is auto-filled when you enter your number',
                style: GoogleFonts.poppins(
                    fontSize: 11, color: AppTheme.primary),
              ),

              const SizedBox(height: 40),

              // ── Save button ───────────────────────────────────────────────
              GestureDetector(
                onTap: _isLoading ? null : _saveAndContinue,
                child: Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: _isLoading
                        ? null
                        : const LinearGradient(
                            colors: [AppTheme.primary, AppTheme.accent]),
                    color: _isLoading
                        ? Colors.white.withValues(alpha: 0.05)
                        : null,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: _isLoading
                        ? null
                        : [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                  ),
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : Text(
                            'Save & Continue',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Skip button ───────────────────────────────────────────────
              Center(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pushReplacementNamed('/home'),
                  child: Text(
                    'Skip for now — add later in profile',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white38,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.white24,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}