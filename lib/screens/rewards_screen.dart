import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/player.dart';
import '../providers/providers.dart';
import '../utils/theme.dart';
import 'leaderboard_screen.dart';

class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(playerProvider);
    final name = ref.watch(nameProvider);

    if (profile == null) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(context, profile),
              _buildXpCard(profile),
              _buildStreakSection(profile),
              _buildBadgesSection(profile),
              _buildTrophiesSection(context, profile, ref),
              _buildLeaderboardButton(context),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, PlayerProfile profile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A0A3C), Color(0xFF0A1A3C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white, size: 16),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                'My Rewards',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Avatar + name
          _buildAvatar(profile),
          const SizedBox(height: 12),
          Text(
            profile.name,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primary, Color(0xFF9C27B0)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Lv.${profile.level} · ${profile.levelTitle}',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _StatPill('⚡', '${profile.xp}', 'XP'),
              _StatPill('📝', '${profile.quizzesPleted}', 'Quizzes'),
              _StatPill('🔥', '${profile.currentStreak}', 'Streak'),
              _StatPill('🏅', '${profile.badgeIds.length}', 'Badges'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(PlayerProfile profile) {
    final imageUrl = profile.profileImageUrl;
    final imagePath = profile.profileImagePath;
    final localFile = imagePath != null ? File(imagePath) : null;
    final hasLocal = localFile != null && localFile.existsSync();

    Widget inner;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      inner = Image.network(
        imageUrl,
        fit: BoxFit.cover,
        width: 72, height: 72,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
            color: Colors.white10,
            child: const Center(
              child: CircularProgressIndicator(
                  color: AppTheme.primary, strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (_, __, ___) => hasLocal
            ? Image.file(localFile!, fit: BoxFit.cover, width: 72, height: 72)
            : _initialsAvatar(profile.name),
      );
    } else if (hasLocal) {
      inner = Image.file(localFile!, fit: BoxFit.cover, width: 72, height: 72);
    } else {
      inner = _initialsAvatar(profile.name);
    }

    return Container(
      width: 72, height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.5),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipOval(child: inner),
    );
  }

  Widget _initialsAvatar(String name) {
    return Container(
      width: 72, height: 72,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [AppTheme.primary, AppTheme.accent]),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: GoogleFonts.poppins(
              fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildXpCard(PlayerProfile profile) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '⚡ XP Progress',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '${profile.xp} / ${profile.xpForNextLevel} XP',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.white38,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: profile.levelProgress,
              minHeight: 10,
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Lv.${profile.level} · ${profile.levelTitle}',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: AppTheme.primary)),
              Text('Next: Lv.${profile.level + 1}',
                  style:
                      GoogleFonts.poppins(fontSize: 11, color: Colors.white38)),
            ],
          ),
          const SizedBox(height: 16),
          // XP breakdown
          Row(
            children: [
              _XpTip('✅ Correct answer', '+10 XP'),
              const SizedBox(width: 8),
              _XpTip('💯 Perfect score', '+50 XP'),
              const SizedBox(width: 8),
              _XpTip('🔥 80%+ score', '+20 XP'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStreakSection(PlayerProfile profile) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFF6B35).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🔥 Daily Streak',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _StreakCard(
                label: 'Current',
                value: '${profile.currentStreak}',
                sub: 'days',
                color: const Color(0xFFFF6B35),
                icon: '🔥',
              ),
              const SizedBox(width: 12),
              _StreakCard(
                label: 'Best',
                value: '${profile.bestStreak}',
                sub: 'days',
                color: const Color(0xFFFFD700),
                icon: '⭐',
              ),
              const SizedBox(width: 12),
              _StreakCard(
                label: 'Quizzes',
                value: '${profile.quizzesPleted}',
                sub: 'total',
                color: AppTheme.accent,
                icon: '📝',
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 7-day visual streak dots
          _buildStreakDots(profile),
        ],
      ),
    );
  }

  Widget _buildStreakDots(PlayerProfile profile) {
    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final filled = profile.currentStreak.clamp(0, 7);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(7, (i) {
        final active = i < filled;
        return Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? const Color(0xFFFF6B35).withValues(alpha: 0.15)
                    : Colors.white.withValues(alpha: 0.04),
                border: Border.all(
                  color: active
                      ? const Color(0xFFFF6B35)
                      : Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Center(
                child: Text(
                  active ? '🔥' : '·',
                  style: TextStyle(
                    fontSize: active ? 16 : 20,
                    color: Colors.white24,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(days[i],
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: active ? const Color(0xFFFF6B35) : Colors.white24,
                  fontWeight: active ? FontWeight.w700 : FontWeight.normal,
                )),
          ],
        );
      }),
    );
  }

  Widget _buildBadgesSection(PlayerProfile profile) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFFFFD700).withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '🏅 Badges',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '${profile.badgeIds.length}/${allBadges.length} earned',
                style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.white38),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: allBadges.map((badge) {
              final earned = profile.badgeIds.contains(badge.id);
              return _BadgeChip(badge: badge, earned: earned);
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTrophiesSection(
      BuildContext context, PlayerProfile profile, WidgetRef ref) {
    final courses = [
      {'id': 'uiux', 'name': 'UI/UX', 'emoji': '🎨'},
      {'id': 'frontend', 'name': 'Frontend', 'emoji': '💻'},
      {'id': 'backend', 'name': 'Backend', 'emoji': '🖥️'},
      {'id': 'data', 'name': 'Data', 'emoji': '📊'},
      {'id': 'mobile', 'name': 'Mobile', 'emoji': '📱'},
      {'id': 'cyber', 'name': 'Cyber', 'emoji': '🛡️'},
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFFCD7F32).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '🏆 Course Trophies',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '${profile.courseTrophies.values.where((v) => v).length}/6',
                style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.white38),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Score ≥ 70% to earn a trophy',
            style: GoogleFonts.poppins(fontSize: 11, color: Colors.white38),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: courses.map((c) {
              final earned = profile.courseTrophies[c['id']] == true;
              return _TrophyItem(
                emoji: c['emoji']!,
                name: c['name']!,
                earned: earned,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A0A3C), Color(0xFF0D1F3C)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: const Color(0xFFFFD700).withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Text('🏆', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Global Leaderboard',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFFD700),
                    ),
                  ),
                  Text(
                    'Top players win airtime & data rewards',
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: Colors.white38),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Color(0xFFFFD700), size: 16),
          ],
        ),
      ),
    );
  }
}

// ── Small reusable widgets ────────────────────────────────────────────────────

class _StatPill extends StatelessWidget {
  final String emoji, value, label;
  const _StatPill(this.emoji, this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 3),
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
        Text(label,
            style: GoogleFonts.poppins(fontSize: 10, color: Colors.white38)),
      ],
    );
  }
}

class _XpTip extends StatelessWidget {
  final String label, xp;
  const _XpTip(this.label, this.xp);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Text(xp,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                )),
            Text(label,
                style: GoogleFonts.poppins(fontSize: 9, color: Colors.white38),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  final String label, value, sub, icon;
  final Color color;
  const _StreakCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 4),
            Text(value,
                style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: color)),
            Text(sub,
                style:
                    GoogleFonts.poppins(fontSize: 10, color: Colors.white38)),
            Text(label,
                style:
                    GoogleFonts.poppins(fontSize: 10, color: Colors.white54)),
          ],
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final BadgeDef badge;
  final bool earned;
  const _BadgeChip({required this.badge, required this.earned});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '${badge.title}: ${badge.description}',
      child: Container(
        width: 72,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: earned
              ? badge.color.withValues(alpha: 0.1)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: earned
                ? badge.color.withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.06),
          ),
        ),
        child: Column(
          children: [
            ColorFiltered(
              colorFilter: earned
                  ? const ColorFilter.mode(
                      Colors.transparent, BlendMode.multiply)
                  : const ColorFilter.matrix([
                      0.2, 0, 0, 0, 0,
                      0, 0.2, 0, 0, 0,
                      0, 0, 0.2, 0, 0,
                      0, 0, 0, 1, 0,
                    ]),
              child: Text(badge.emoji,
                  style: TextStyle(
                      fontSize: 26,
                      color: earned ? null : Colors.white24)),
            ),
            const SizedBox(height: 5),
            Text(
              badge.title,
              style: GoogleFonts.poppins(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: earned ? badge.color : Colors.white24,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}

class _TrophyItem extends StatelessWidget {
  final String emoji, name;
  final bool earned;
  const _TrophyItem(
      {required this.emoji, required this.name, required this.earned});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: earned
                ? const Color(0xFFFFD700).withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.04),
            border: Border.all(
              color: earned
                  ? const Color(0xFFFFD700).withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Center(
            child: Text(
              earned ? '🏆' : emoji,
              style: TextStyle(
                  fontSize: 22,
                  color: earned ? null : Colors.white.withValues(alpha: 0.2)),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          name,
          style: GoogleFonts.poppins(
            fontSize: 10,
            color: earned ? const Color(0xFFFFD700) : Colors.white24,
            fontWeight: earned ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}