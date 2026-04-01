import 'package:flutter/material.dart';

// ── Player model ──────────────────────────────────────────────────────────────
class PlayerProfile {
  final String name;
  final int xp;
  final int totalScore;
  final int quizzesPleted;
  final int currentStreak;
  final int bestStreak;
  final List<String> badgeIds;
  final Map<String, bool> courseTrophies;
  final DateTime lastPlayedDate;
  final bool isPremium;
  final String? profileImagePath;  // local path (kept for offline fallback)
  final String? profileImageUrl;   // Supabase public URL (used for display)
  final String? email;             // used for Paystack payments

  const PlayerProfile({
    required this.name,
    required this.xp,
    required this.totalScore,
    required this.quizzesPleted,
    required this.currentStreak,
    required this.bestStreak,
    required this.badgeIds,
    required this.courseTrophies,
    required this.lastPlayedDate,
    this.isPremium = false,
    this.profileImagePath,
    this.profileImageUrl,
    this.email,
  });

  // XP → Level
  int get level {
    if (xp < 100) return 1;
    if (xp < 300) return 2;
    if (xp < 600) return 3;
    if (xp < 1000) return 4;
    if (xp < 1500) return 5;
    if (xp < 2500) return 6;
    if (xp < 4000) return 7;
    if (xp < 6000) return 8;
    if (xp < 9000) return 9;
    return 10;
  }

  String get levelTitle {
    const titles = [
      '', 'Beginner', 'Learner', 'Explorer', 'Apprentice',
      'Practitioner', 'Skilled', 'Advanced', 'Expert', 'Master', 'Legend'
    ];
    return titles[level.clamp(1, 10)];
  }

  int get xpForNextLevel {
    const thresholds = [0, 100, 300, 600, 1000, 1500, 2500, 4000, 6000, 9000, 99999];
    return thresholds[(level).clamp(0, 10)];
  }

  int get xpForCurrentLevel {
    const thresholds = [0, 0, 100, 300, 600, 1000, 1500, 2500, 4000, 6000, 9000];
    return thresholds[(level).clamp(0, 10)];
  }

  double get levelProgress {
    final curr = xpForCurrentLevel;
    final next = xpForNextLevel;
    if (next == curr) return 1.0;
    return ((xp - curr) / (next - curr)).clamp(0.0, 1.0);
  }

  PlayerProfile copyWith({
    String? name,
    int? xp,
    int? totalScore,
    int? quizzesPleted,
    int? currentStreak,
    int? bestStreak,
    List<String>? badgeIds,
    Map<String, bool>? courseTrophies,
    DateTime? lastPlayedDate,
    bool? isPremium,
    String? profileImagePath,
    String? profileImageUrl,
    String? email,
  }) {
    return PlayerProfile(
      name: name ?? this.name,
      xp: xp ?? this.xp,
      totalScore: totalScore ?? this.totalScore,
      quizzesPleted: quizzesPleted ?? this.quizzesPleted,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      badgeIds: badgeIds ?? this.badgeIds,
      courseTrophies: courseTrophies ?? this.courseTrophies,
      lastPlayedDate: lastPlayedDate ?? this.lastPlayedDate,
      isPremium: isPremium ?? this.isPremium,
      profileImagePath: profileImagePath ?? this.profileImagePath,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      email: email ?? this.email,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'xp': xp,
    'totalScore': totalScore,
    'quizzesPleted': quizzesPleted,
    'currentStreak': currentStreak,
    'bestStreak': bestStreak,
    'badgeIds': badgeIds,
    'courseTrophies': courseTrophies,
    'lastPlayedDate': lastPlayedDate.toIso8601String(),
    'isPremium': isPremium,
    'profileImagePath': profileImagePath,
    'profileImageUrl': profileImageUrl,
    'email': email,
  };

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
    name: json['name'] ?? '',
    xp: json['xp'] ?? 0,
    totalScore: json['totalScore'] ?? 0,
    quizzesPleted: json['quizzesPleted'] ?? 0,
    currentStreak: json['currentStreak'] ?? 0,
    bestStreak: json['bestStreak'] ?? 0,
    badgeIds: List<String>.from(json['badgeIds'] ?? []),
    courseTrophies: Map<String, bool>.from(json['courseTrophies'] ?? {}),
    lastPlayedDate: DateTime.tryParse(json['lastPlayedDate'] ?? '') ?? DateTime.now(),
    isPremium: json['isPremium'] ?? false,
    profileImagePath: json['profileImagePath'],
    profileImageUrl: json['profileImageUrl'],
    email: json['email'],
  );

  factory PlayerProfile.empty(String name) => PlayerProfile(
    name: name,
    xp: 0,
    totalScore: 0,
    quizzesPleted: 0,
    currentStreak: 0,
    bestStreak: 0,
    badgeIds: [],
    courseTrophies: {},
    lastPlayedDate: DateTime.now().subtract(const Duration(days: 2)),
    isPremium: false,
    profileImagePath: null,
    profileImageUrl: null,
    email: null,
  );
}

// ── Badge definitions ─────────────────────────────────────────────────────────
class BadgeDef {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final Color color;

  const BadgeDef({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.color,
  });
}

const List<BadgeDef> allBadges = [
  BadgeDef(
    id: 'first_quiz',
    title: 'First Step',
    description: 'Complete your first quiz',
    emoji: '🎯',
    color: Color(0xFF7C4DFF),
  ),
  BadgeDef(
    id: 'perfect_score',
    title: 'Perfect Score',
    description: 'Score 10/10 on any quiz',
    emoji: '💯',
    color: Color(0xFFFFD700),
  ),
  BadgeDef(
    id: 'streak_3',
    title: 'On Fire',
    description: 'Achieve a 3-day streak',
    emoji: '🔥',
    color: Color(0xFFFF6B35),
  ),
  BadgeDef(
    id: 'streak_7',
    title: 'Week Warrior',
    description: 'Achieve a 7-day streak',
    emoji: '⚡',
    color: Color(0xFF00E5FF),
  ),
  BadgeDef(
    id: 'all_courses',
    title: 'All-Rounder',
    description: 'Complete all 6 courses',
    emoji: '🌟',
    color: Color(0xFF69FF80),
  ),
  BadgeDef(
    id: 'xp_500',
    title: 'XP Hunter',
    description: 'Earn 500 XP',
    emoji: '💎',
    color: Color(0xFF00BCD4),
  ),
  BadgeDef(
    id: 'xp_1000',
    title: 'XP Master',
    description: 'Earn 1000 XP',
    emoji: '👑',
    color: Color(0xFFFFB347),
  ),
  BadgeDef(
    id: 'top3',
    title: 'Podium',
    description: 'Reach top 3 on leaderboard',
    emoji: '🏆',
    color: Color(0xFFFFD700),
  ),
];

// ── Leaderboard entry ─────────────────────────────────────────────────────────
class LeaderboardEntry {
  final String name;
  final int xp;
  final int totalScore;
  final int level;
  final String levelTitle;
  final int quizzesPleted;
  final bool isPremium;
  final String? profileImageUrl; // ← ADDED

  const LeaderboardEntry({
    required this.name,
    required this.xp,
    required this.totalScore,
    required this.level,
    required this.levelTitle,
    required this.quizzesPleted,
    this.isPremium = false,
    this.profileImageUrl, // ← ADDED
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'xp': xp,
    'totalScore': totalScore,
    'level': level,
    'levelTitle': levelTitle,
    'quizzesPleted': quizzesPleted,
    'isPremium': isPremium,
    'profileImageUrl': profileImageUrl, // ← ADDED
  };

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      LeaderboardEntry(
        name: json['name'] ?? '',
        xp: json['xp'] ?? 0,
        totalScore: json['totalScore'] ?? 0,
        level: json['level'] ?? 1,
        levelTitle: json['levelTitle'] ?? 'Beginner',
        quizzesPleted: json['quizzesPleted'] ?? 0,
        isPremium: json['isPremium'] ?? false,
        profileImageUrl: json['profileImageUrl'], // ← ADDED
      );
}

// ── Reward prize tiers (Free) ─────────────────────────────────────────────────
class RewardTier {
  final int rank;
  final String prize;
  final String amount;
  final String emoji;
  final Color color;

  const RewardTier({
    required this.rank,
    required this.prize,
    required this.amount,
    required this.emoji,
    required this.color,
  });
}

const List<RewardTier> rewardTiers = [
  RewardTier(rank: 1, prize: 'Data', amount: '1GB', emoji: '🥇', color: Color(0xFFFFD700)),
  RewardTier(rank: 2, prize: 'Data', amount: '500MB', emoji: '🥈', color: Color(0xFFB0BEC5)),
  RewardTier(rank: 3, prize: 'Data', amount: '250MB', emoji: '🥉', color: Color(0xFFCD7F32)),
  RewardTier(rank: 4, prize: 'Data', amount: '150MB', emoji: '🎁', color: Color(0xFF7C4DFF)),
  RewardTier(rank: 5, prize: 'Data', amount: '100MB', emoji: '🎁', color: Color(0xFF7C4DFF)),
];

// ── Reward prize tiers (Premium) ──────────────────────────────────────────────
const List<RewardTier> premiumRewardTiers = [
  RewardTier(rank: 1, prize: 'Cash Prize', amount: '₦5,000', emoji: '🥇', color: Color(0xFFFFD700)),
  RewardTier(rank: 2, prize: 'Cash Prize', amount: '₦3,000', emoji: '🥈', color: Color(0xFFB0BEC5)),
  RewardTier(rank: 3, prize: 'Cash Prize', amount: '₦1,500', emoji: '🥉', color: Color(0xFFCD7F32)),
  RewardTier(rank: 4, prize: 'Cash Prize', amount: '₦1,000', emoji: '🎁', color: Color(0xFF7C4DFF)),
  RewardTier(rank: 5, prize: 'Cash Prize', amount: '₦500', emoji: '🎁', color: Color(0xFF7C4DFF)),
];