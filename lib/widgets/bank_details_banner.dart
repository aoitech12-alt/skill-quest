import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Drop this widget at the top of your HomeScreen body.
/// It auto-hides once the user has saved bank details.
class BankDetailsBanner extends StatefulWidget {
  const BankDetailsBanner({super.key});

  @override
  State<BankDetailsBanner> createState() => _BankDetailsBannerState();
}

class _BankDetailsBannerState extends State<BankDetailsBanner>
    with SingleTickerProviderStateMixin {
  bool _hasBankDetails = true; // assume true until checked (avoids flash)
  bool _dismissed = false;
  late AnimationController _animController;
  late Animation<double> _slideAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _slideAnim = Tween<double>(begin: -1, end: 0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );
    _checkBankDetails();
  }

  Future<void> _checkBankDetails() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    final result = await Supabase.instance.client
        .from('user_bank_accounts')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();

    if (mounted) {
      setState(() => _hasBankDetails = result != null);
      if (!_hasBankDetails) _animController.forward();
    }
  }

  void _dismiss() {
    _animController.reverse().then((_) {
      if (mounted) setState(() => _dismissed = true);
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasBankDetails || _dismissed) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -1),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: _animController,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          ),
        );
      },
      child: _BannerCard(
        onAddTap: () {
          _dismiss();
          Navigator.pushNamed(context, '/bank-setup').then((_) {
            // Re-check after returning from bank setup
            setState(() {
              _hasBankDetails = true; // reset to re-check
              _dismissed = false;
            });
            _checkBankDetails();
          });
        },
        onDismiss: _dismiss,
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  final VoidCallback onAddTap;
  final VoidCallback onDismiss;

  const _BannerCard({required this.onAddTap, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primaryContainer,
            colorScheme.secondaryContainer,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.account_balance_rounded,
                color: colorScheme.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add your bank account',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Get your prize money sent automatically when you win.',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onPrimaryContainer.withOpacity(0.75),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Action buttons
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Dismiss
                GestureDetector(
                  onTap: onDismiss,
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: colorScheme.onPrimaryContainer.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 8),
                // Add button
                GestureDetector(
                  onTap: onAddTap,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Add now',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}