import 'dart:convert';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/player.dart';

const _kProfile = 'player_profile';
const _kLeaderboard = 'global_leaderboard';

class PlayerNotifier extends StateNotifier<PlayerProfile?> {
  PlayerNotifier() : super(null);

  Future<void> load(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('${_kProfile}_$name');
    if (raw != null) {
      state = PlayerProfile.fromJson(jsonDecode(raw));
    } else {
      state = PlayerProfile.empty(name);
    }
  }

  Future<void> _save() async {
    if (state == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        '${_kProfile}_${state!.name}', jsonEncode(state!.toJson()));
  }

  // ── Upsert to Supabase 'profile' table ───────────────────────────────────
  // Table: profile | Columns: name (primary key), image (text), email (text)
  Future<void> _saveToSupabase({String? image, String? email}) async {
    if (state == null) return;
    try {
      final supabase = Supabase.instance.client;
      final data = <String, dynamic>{'name': state!.name};
      if (image != null) data['image'] = image;
      if (email != null) data['email'] = email;
      await supabase.from('profile').upsert(data, onConflict: 'name');
    } catch (_) {
      // Supabase unavailable — local data still intact
    }
  }

  // ── Create profile row on first signup ───────────────────────────────────
  Future<void> createProfile(String name) async {
    try {
      final supabase = Supabase.instance.client;
      await supabase.from('profile').upsert(
        {'name': name, 'image': null, 'email': null},
        onConflict: 'name',
        ignoreDuplicates: true,
      );
    } catch (_) {
      // Supabase unavailable — local profile still created
    }
  }

  Future<void> upgradeToPremium() async {
    if (state == null) return;
    state = state!.copyWith(isPremium: true);
    await _save();
    await _updateLeaderboard(state!);
  }

  // ── Save email locally + to Supabase profile table ───────────────────────
  Future<void> updateEmail(String email) async {
    if (state == null) return;
    state = state!.copyWith(email: email);
    await _save();
    await _saveToSupabase(email: email);
  }

  Future<void> savePayout({
    required String name,
    required String bank,
    required String account,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key =
        'payout_${state?.name ?? "user"}_${DateTime.now().millisecondsSinceEpoch}';
    await prefs.setString(
        key, '$name|$bank|$account|${DateTime.now().toIso8601String()}');
  }

  // ── Upload image to Storage + save URL to profile table ──────────────────
  Future<String?> updateProfileImage(String imagePath) async {
    if (state == null) return null;

    // Save locally first for instant display
    state = state!.copyWith(profileImagePath: imagePath);
    await _save();

    String? publicUrl;
    try {
      final supabase = Supabase.instance.client;
      final ext =
          p.extension(imagePath).isNotEmpty ? p.extension(imagePath) : '.jpg';
      final safeName = state!.name
          .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')
          .toLowerCase();
      final fileName =
          '${safeName}_${DateTime.now().millisecondsSinceEpoch}$ext';
      final fileBytes = await File(imagePath).readAsBytes();

      // 1️⃣ Upload to Supabase Storage bucket 'profile-pics'
      await supabase.storage.from('profile-pics').uploadBinary(
        fileName,
        fileBytes,
        fileOptions: FileOptions(
          contentType:
              ext.toLowerCase() == '.png' ? 'image/png' : 'image/jpeg',
          upsert: true,
        ),
      );

      // 2️⃣ Get public URL
      publicUrl =
          supabase.storage.from('profile-pics').getPublicUrl(fileName);

      // 3️⃣ Save URL to local state
      state = state!.copyWith(profileImageUrl: publicUrl);
      await _save();

      // 4️⃣ Save image URL to Supabase 'profile' table column 'image'
      await _saveToSupabase(image: publicUrl);
    } catch (_) {
      // Upload failed — local copy still works as fallback
    }

    return publicUrl;
  }

  Future<List<String>> recordQuiz({
    required String courseId,
    required int score,
    required int total,
  }) async {
    if (state == null) return [];
    final profile = state!;
    final pct = score / total;

    int earnedXp = score * 10;
    if (pct == 1.0) earnedXp += 50;
    if (pct >= 0.8) earnedXp += 20;
    if (profile.isPremium) earnedXp = (earnedXp * 1.5).round();

    final now = DateTime.now();
    final last = profile.lastPlayedDate;
    final daysSinceLast = now.difference(last).inDays;
    int newStreak = profile.currentStreak;
    if (daysSinceLast == 0) {
    } else if (daysSinceLast == 1) {
      newStreak++;
    } else {
      newStreak = 1;
    }
    final newBest =
        newStreak > profile.bestStreak ? newStreak : profile.bestStreak;

    final newTrophies = Map<String, bool>.from(profile.courseTrophies);
    if (pct >= 0.7) newTrophies[courseId] = true;

    final newXp = profile.xp + earnedXp;
    final newTotal = profile.totalScore + score;
    final newQuizzes = profile.quizzesPleted + 1;

    final existing = Set<String>.from(profile.badgeIds);
    final newlyEarned = <String>[];

    void tryEarn(String id) {
      if (!existing.contains(id)) {
        existing.add(id);
        newlyEarned.add(id);
      }
    }

    if (newQuizzes >= 1) tryEarn('first_quiz');
    if (score == total) tryEarn('perfect_score');
    if (newStreak >= 3) tryEarn('streak_3');
    if (newStreak >= 7) tryEarn('streak_7');
    if (newTrophies.values.where((v) => v).length >= 6) tryEarn('all_courses');
    if (newXp >= 500) tryEarn('xp_500');
    if (newXp >= 1000) tryEarn('xp_1000');

    state = profile.copyWith(
      xp: newXp,
      totalScore: newTotal,
      quizzesPleted: newQuizzes,
      currentStreak: newStreak,
      bestStreak: newBest,
      badgeIds: existing.toList(),
      courseTrophies: newTrophies,
      lastPlayedDate: now,
    );

    await _save();
    await _updateLeaderboard(state!);
    return newlyEarned;
  }

  Future<void> _updateLeaderboard(PlayerProfile p) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLeaderboard);
    List<dynamic> board = raw != null ? jsonDecode(raw) : [];

    final entry = LeaderboardEntry(
      name: p.name,
      xp: p.xp,
      totalScore: p.totalScore,
      level: p.level,
      levelTitle: p.levelTitle,
      quizzesPleted: p.quizzesPleted,
      isPremium: p.isPremium,
    );

    final idx = board.indexWhere((e) => e['name'] == p.name);
    if (idx >= 0) {
      board[idx] = entry.toJson();
    } else {
      board.add(entry.toJson());
    }
    board.sort((a, b) => (b['xp'] as int).compareTo(a['xp'] as int));
    await prefs.setString(_kLeaderboard, jsonEncode(board));
  }
}

final newBadgesProvider = StateProvider<List<String>>((ref) => []);