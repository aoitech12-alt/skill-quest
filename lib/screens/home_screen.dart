import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/courses.dart';
import '../models/player.dart';
import '../providers/providers.dart';
import '../services/auth_service.dart';
import '../utils/theme.dart';
import '../widgets/bank_details_banner.dart'; // 👈 add this import
import 'level_select_screen.dart';
import 'rewards_screen.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';
import 'premium_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Always load from Supabase auth user — works after logout/login too
      final displayName = ref.read(authDisplayNameProvider);
      if (displayName.isNotEmpty) {
        ref.read(nameProvider.notifier).state = displayName;
        await ref.read(playerProvider.notifier).load(displayName);
        // Also save to SharedPreferences as fallback
        await saveName(displayName);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerProvider);
    final savedName = ref.watch(savedNameProvider);

    return Scaffold(
      drawer: _AppDrawer(player: player, ref: ref),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context, player, savedName, ref),
            const BankDetailsBanner(), // 👈 banner goes here
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.0,
                ),
                itemCount: allCourses.length,
                itemBuilder: (context, index) => _CourseCard(
                  course: allCourses[index],
                  onTap: () => _onCourseTap(
                      context, ref, allCourses[index], player?.name ?? ''),
                ),
              ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, PlayerProfile? player,
      AsyncValue<String> savedName, WidgetRef ref) {
    final displayName = player?.name.isNotEmpty == true
        ? player!.name
        : (savedName.valueOrNull ?? '');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Builder(
                builder: (ctx) => GestureDetector(
                  onTap: () => Scaffold.of(ctx).openDrawer(),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _HamLine(width: 18),
                        const SizedBox(height: 4),
                        _HamLine(width: 12),
                        const SizedBox(height: 4),
                        _HamLine(width: 15),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.accent]),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Center(
                    child: Text('⚡', style: TextStyle(fontSize: 18))),
              ),
              const SizedBox(width: 8),
              Text('SkillQuest',
                  style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(
                        builder: (_) => const LeaderboardScreen())),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.25)),
                  ),
                  child: const Center(
                      child: Text('🏆', style: TextStyle(fontSize: 18))),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  if (displayName.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(
                          'Complete a quiz first to unlock rewards!',
                          style: GoogleFonts.poppins()),
                      backgroundColor: AppTheme.primary,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ));
                    return;
                  }
                  Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const RewardsScreen()));
                },
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.25)),
                  ),
                  child: const Center(
                      child: Text('⚡', style: TextStyle(fontSize: 18))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            displayName.isNotEmpty
                ? 'Welcome back, $displayName 👋'
                : 'Choose a course to start',
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.white54),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Center(
        child: Text('Made with ❤️ in Lagos – AOI TECH',
            style: GoogleFonts.poppins(fontSize: 11, color: Colors.white24)),
      ),
    );
  }

  void _onCourseTap(BuildContext context, WidgetRef ref, CourseData course,
      String name) {
    ref.read(selectedCourseProvider.notifier).state = course;
    ref.read(quizAnswersProvider.notifier).reset();
    ref.read(nameProvider.notifier).state = name;
    if (name.isNotEmpty) ref.read(playerProvider.notifier).load(name);
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const LevelSelectScreen()));
  }
}

// ── Hamburger line ────────────────────────────────────────────────────────────
class _HamLine extends StatelessWidget {
  final double width;
  const _HamLine({required this.width});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: width, height: 2,
      decoration: BoxDecoration(
        color: Colors.white70,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

// ── App Drawer ────────────────────────────────────────────────────────────────
class _AppDrawer extends StatelessWidget {
  final PlayerProfile? player;
  final WidgetRef ref;
  const _AppDrawer({required this.player, required this.ref});

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(playerProvider);
    final name = profile?.name ?? '';
    final imageUrl = profile?.profileImageUrl;
    final imagePath = profile?.profileImagePath;

    return Drawer(
      backgroundColor: const Color(0xFF0D0D1A),
      child: SafeArea(
        child: Column(
          children: [
            // ── Header ───────────────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A0A3C), Color(0xFF0A1A3C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Logo row ────────────────────────────────────────────────
                  Row(
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [AppTheme.primary, AppTheme.accent]),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                            child: Text('⚡', style: TextStyle(fontSize: 22))),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SkillQuest',
                              style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white)),
                          Text('by AOI TECH',
                              style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: AppTheme.accent,
                                  letterSpacing: 1)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Avatar + name ────────────────────────────────────────────
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor:
                            AppTheme.primary.withValues(alpha: 0.3),
                        backgroundImage: imageUrl != null
                            ? NetworkImage(imageUrl) as ImageProvider
                            : imagePath != null &&
                                    File(imagePath).existsSync()
                                ? FileImage(File(imagePath))
                                : null,
                        child: (imageUrl == null &&
                                (imagePath == null ||
                                    !File(imagePath).existsSync()))
                            ? Text(
                                name.isNotEmpty ? name[0].toUpperCase() : '?',
                                style: GoogleFonts.poppins(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isNotEmpty ? name : 'User',
                              style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (profile != null)
                              Text(
                                'Lv.${profile.level} · ${profile.levelTitle}',
                                style: GoogleFonts.poppins(
                                    fontSize: 11, color: AppTheme.primary),
                              )
                            else
                              Text('New Player',
                                  style: GoogleFonts.poppins(
                                      fontSize: 11, color: Colors.white38)),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // ── XP + streak ──────────────────────────────────────────────
                  if (profile != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('⚡', style: TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        Text('${profile.xp} XP',
                            style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(width: 12),
                        const Text('🔥', style: TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        Text('${profile.currentStreak} day streak',
                            style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: const Color(0xFFFF6B35),
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // ── Nav items ─────────────────────────────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _DrawerItem(
                      icon: Icons.home_rounded,
                      label: 'Home',
                      onTap: () => Navigator.pop(context)),
                  _DrawerItem(
                      icon: Icons.person_rounded,
                      label: 'Profile',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ProfileScreen()));
                      }),
                  _DrawerItem(
                      icon: Icons.leaderboard_rounded,
                      label: 'Leaderboard',
                      badge: '🏆',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LeaderboardScreen()));
                      }),
                  _DrawerItem(
                      icon: Icons.star_rounded,
                      label: 'My Rewards',
                      badge: '⚡',
                      onTap: () {
                        Navigator.pop(context);
                        if (name.isEmpty) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RewardsScreen()));
                      }),
                  _DrawerItem(
                      icon: Icons.workspace_premium_rounded,
                      label: 'Premium',
                      badge: '👑',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PremiumScreen()));
                      }),
                  const Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Divider(color: Colors.white10, height: 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                    child: Text('APP INFO',
                        style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: Colors.white24,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600)),
                  ),
                  _DrawerItem(
                      icon: Icons.info_outline_rounded,
                      label: 'About SkillQuest',
                      onTap: () {
                        Navigator.pop(context);
                        _showAboutDialog(context);
                      }),
                ],
              ),
            ),

            // ── Logout button ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: GestureDetector(
                onTap: () => _confirmLogout(context),
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: Colors.redAccent.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.logout_rounded,
                          color: Colors.redAccent, size: 18),
                      const SizedBox(width: 8),
                      Text('Log Out',
                          style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.redAccent)),
                    ],
                  ),
                ),
              ),
            ),

            // ── Footer ───────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  const Divider(color: Colors.white10, height: 1),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [AppTheme.primary, AppTheme.accent]),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Center(
                            child: Text('⚡', style: TextStyle(fontSize: 12))),
                      ),
                      const SizedBox(width: 8),
                      Text('AOI TECH',
                          style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white38,
                              letterSpacing: 2)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('v1.0.0 · Lagos, Nigeria 🇳🇬',
                      style: GoogleFonts.poppins(
                          fontSize: 10, color: Colors.white24)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60, height: 60,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.accent]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                    child: Text('⚡', style: TextStyle(fontSize: 30))),
              ),
              const SizedBox(height: 14),
              Text('SkillQuest',
                  style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
              Text('by AOI TECH',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: AppTheme.accent)),
              const SizedBox(height: 12),
              Text(
                'A competitive tech quiz app that tests your knowledge across 6 courses — with XP, badges, streaks and real rewards.',
                style: GoogleFonts.poppins(
                    fontSize: 12, color: Colors.white54, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text('Version 1.0.0',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: Colors.white24)),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => Navigator.of(dialogContext).pop(),
                child: Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppTheme.primary, Color(0xFF9C27B0)]),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text('Close',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24)),
        title: Text('Log Out?',
            style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.white)),
        content: Text(
          'You will be signed out of your account.',
          style: GoogleFonts.poppins(
              fontSize: 13, color: Colors.white60, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Cancel',
                style: GoogleFonts.poppins(color: Colors.white38)),
          ),
          GestureDetector(
            onTap: () async {
              Navigator.of(dialogContext).pop();
              await AuthService().signOut();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.4)),
              ),
              child: Text('Log Out',
                  style: GoogleFonts.poppins(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Drawer item ───────────────────────────────────────────────────────────────
class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final VoidCallback onTap;
  const _DrawerItem(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.badge});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white60, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.8))),
            ),
            if (badge != null)
              Text(badge!, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

// ── Course card ───────────────────────────────────────────────────────────────
class _CourseCard extends StatefulWidget {
  final CourseData course;
  final VoidCallback onTap;
  const _CourseCard({required this.course, required this.onTap});

  @override
  State<_CourseCard> createState() => _CourseCardState();
}

class _CourseCardState extends State<_CourseCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.95,
      upperBound: 1.0,
    )..value = 1.0;
    _scale = _ctrl;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.reverse(),
      onTapUp: (_) {
        _ctrl.forward();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.forward(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: widget.course.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.course.gradient.first.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(widget.course.icon,
                      color: Colors.white, size: 22),
                ),
                const Spacer(),
                Text(
                  widget.course.name,
                  style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  widget.course.tagline,
                  style: GoogleFonts.poppins(
                      fontSize: 10, color: Colors.white70),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.layers_rounded,
                        color: Colors.white54, size: 11),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        '5 levels · 50 questions',
                        style: GoogleFonts.poppins(
                            fontSize: 10, color: Colors.white54),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}