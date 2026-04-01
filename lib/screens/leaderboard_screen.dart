import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/player.dart';
import '../providers/providers.dart';
import '../utils/theme.dart';

// ── Live leaderboard provider (real-time stream from Supabase) ────────────────
final liveLeaderboardProvider = StreamProvider<List<LeaderboardEntry>>((ref) {
  final supabase = Supabase.instance.client;

  return supabase
      .from('profile')
      .stream(primaryKey: ['email'])
      .order('xp', ascending: false)
      .map((rows) => rows
          .where((r) => (r['name'] ?? '').toString().isNotEmpty)
          .map((r) {
            final xp = (r['xp'] as int?) ?? 0;
            int level = 1;
            if (xp >= 9000) {
              level = 10;
            } else if (xp >= 6000) {
              level = 9;
            } else if (xp >= 4000) {
              level = 8;
            } else if (xp >= 2500) {
              level = 7;
            } else if (xp >= 1500) {
              level = 6;
            } else if (xp >= 1000) {
              level = 5;
            } else if (xp >= 600) {
              level = 4;
            } else if (xp >= 300) {
              level = 3;
            } else if (xp >= 100) {
              level = 2;
            }

            const titles = [
              '', 'Beginner', 'Learner', 'Explorer',
              'Apprentice', 'Practitioner', 'Skilled', 'Advanced',
              'Expert', 'Master', 'Legend'
            ];

            return LeaderboardEntry(
              name: r['name'] ?? '',
              xp: xp,
              totalScore: (r['total_score'] as int?) ?? 0,
              level: level,
              levelTitle: titles[level.clamp(1, 10)],
              quizzesPleted: (r['quizzes_pleted'] as int?) ?? 0,
              isPremium: (r['is_premium'] as bool?) ?? false,
              profileImageUrl: r['profile_image_url'] ?? r['image'],
            );
          })
          .toList());
});

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boardAsync = ref.watch(liveLeaderboardProvider);
    final currentName = ref.watch(authDisplayNameProvider); // ← fixed: imported via providers.dart

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildRewardBanner(),
            Expanded(
              child: boardAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppTheme.primary),
                ),
                error: (e, _) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wifi_off_rounded,
                          color: Colors.white24, size: 48),
                      const SizedBox(height: 12),
                      Text('Could not load leaderboard',
                          style: GoogleFonts.poppins(color: Colors.white54)),
                      const SizedBox(height: 6),
                      Text('Check your connection and try again',
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: Colors.white24)),
                    ],
                  ),
                ),
                data: (entries) => entries.isEmpty
                    ? _buildEmpty()
                    : _buildBoard(entries, currentName),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🏆', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text('No players yet!',
              style: GoogleFonts.poppins(
                  fontSize: 18, fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 8),
          Text('Be the first to complete a quiz',
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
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
          Text('Leaderboard',
              style: GoogleFonts.poppins(
                  fontSize: 22, fontWeight: FontWeight.w800,
                  color: Colors.white)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppTheme.primary, Color(0xFF9C27B0)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6, height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.greenAccent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text('Live',
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRewardBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1040), Color(0xFF0D1F3C)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: const Color(0xFFFFD700).withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🏆', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text('Monthly Rewards',
                  style: GoogleFonts.poppins(
                      fontSize: 15, fontWeight: FontWeight.w700,
                      color: Color(0xFFFFD700))),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.3)),
                ),
                child: Text('Resets in 18d',
                    style: GoogleFonts.poppins(
                        fontSize: 10, color: Color(0xFFFFD700),
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('Free  ',
                  style: GoogleFonts.poppins(
                      fontSize: 10, color: Colors.white38,
                      fontWeight: FontWeight.w600)),
              ...rewardTiers.map((t) => Expanded(child: _RewardTile(tier: t))),
            ],
          ),
          const SizedBox(height: 6),
          Container(
              height: 1,
              color: const Color(0xFFFFD700).withValues(alpha: 0.15)),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('👑PRO ',
                  style: GoogleFonts.poppins(
                      fontSize: 10, color: Color(0xFFFFD700),
                      fontWeight: FontWeight.w700)),
              ...premiumRewardTiers
                  .map((t) => Expanded(child: _RewardTile(tier: t, isPremium: true))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBoard(List<LeaderboardEntry> entries, String currentName) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final entry = entries[i];
        final rank = i + 1;
        final isMe = entry.name.toLowerCase() == currentName.toLowerCase();
        return _LeaderboardRow(entry: entry, rank: rank, isMe: isMe);
      },
    );
  }
}

// ── Reward tile ───────────────────────────────────────────────────────────────
class _RewardTile extends StatelessWidget {
  final RewardTier tier;
  final bool isPremium;
  const _RewardTile({required this.tier, this.isPremium = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(tier.emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 3),
        Text(
          tier.amount,
          style: GoogleFonts.poppins(
            fontSize: isPremium ? 10 : 11,
            fontWeight: FontWeight.w700,
            color: isPremium ? const Color(0xFFFFD700) : tier.color,
          ),
        ),
        Text('#${tier.rank}',
            style: GoogleFonts.poppins(fontSize: 9, color: Colors.white38)),
      ],
    );
  }
}

// ── Leaderboard row ───────────────────────────────────────────────────────────
class _LeaderboardRow extends StatelessWidget {
  final LeaderboardEntry entry;
  final int rank;
  final bool isMe;

  const _LeaderboardRow({
    required this.entry,
    required this.rank,
    required this.isMe,
  });

  Color get _rankColor {
    switch (rank) {
      case 1: return const Color(0xFFFFD700);
      case 2: return const Color(0xFFB0BEC5);
      case 3: return const Color(0xFFCD7F32);
      default: return Colors.white24;
    }
  }

  String get _rankEmoji {
    switch (rank) {
      case 1: return '🥇';
      case 2: return '🥈';
      case 3: return '🥉';
      default: return '#$rank';
    }
  }

  String? get _prize {
    final tiers = entry.isPremium ? premiumRewardTiers : rewardTiers;
    final tier = tiers.where((t) => t.rank == rank).firstOrNull;
    return tier != null ? '${tier.emoji} ${tier.amount}' : null;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isMe
            ? AppTheme.primary.withValues(alpha: 0.12)
            : AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isMe
              ? AppTheme.primary.withValues(alpha: 0.4)
              : rank <= 3
                  ? _rankColor.withValues(alpha: 0.25)
                  : Colors.white.withValues(alpha: 0.06),
          width: isMe ? 1.5 : 1,
        ),
        boxShadow: rank <= 3
            ? [
                BoxShadow(
                  color: _rankColor.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ]
            : null,
      ),
      child: Row(
        children: [
          // ── Rank ──────────────────────────────────────────────────────────
          SizedBox(
            width: 36,
            child: Center(
              child: rank <= 3
                  ? Text(_rankEmoji, style: const TextStyle(fontSize: 20))
                  : Text('#$rank',
                      style: GoogleFonts.poppins(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: Colors.white38)),
            ),
          ),
          const SizedBox(width: 10),

          // ── Avatar ────────────────────────────────────────────────────────
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  _rankColor.withValues(alpha: 0.6),
                  AppTheme.primary.withValues(alpha: 0.6),
                ],
              ),
            ),
            child: ClipOval(
              child: entry.profileImageUrl != null &&
                      entry.profileImageUrl!.isNotEmpty
                  ? Image.network(
                      entry.profileImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _initialsWidget(),
                    )
                  : _initialsWidget(),
            ),
          ),
          const SizedBox(width: 12),

          // ── Name + level ──────────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.name,
                        style: GoogleFonts.poppins(
                          fontSize: 14, fontWeight: FontWeight.w700,
                          color: isMe ? AppTheme.accent : Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('You',
                            style: GoogleFonts.poppins(
                                fontSize: 9, color: AppTheme.accent,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                    if (entry.isPremium) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('👑', style: TextStyle(fontSize: 9)),
                      ),
                    ],
                  ],
                ),
                Text(
                  'Lv.${entry.level} · ${entry.levelTitle} · ${entry.quizzesPleted} quizzes',
                  style: GoogleFonts.poppins(fontSize: 11, color: Colors.white38),
                ),
              ],
            ),
          ),

          // ── XP + prize ────────────────────────────────────────────────────
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('⚡', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 3),
                  Text('${entry.xp} XP',
                      style: GoogleFonts.poppins(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: _rankColor)),
                ],
              ),
              if (_prize != null) ...[
                const SizedBox(height: 3),
                Text(_prize!,
                    style: GoogleFonts.poppins(
                        fontSize: 10, color: Colors.white38,
                        fontWeight: FontWeight.w600)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _initialsWidget() {
    return Container(
      width: 42, height: 42,
      color: Colors.transparent,
      child: Center(
        child: Text(
          entry.name.isNotEmpty ? entry.name[0].toUpperCase() : '?',
          style: GoogleFonts.poppins(
              fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
        ),
      ),
    );
  }
}