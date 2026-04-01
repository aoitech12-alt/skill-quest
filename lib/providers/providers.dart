import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as p;
import '../data/courses.dart';
import '../models/player.dart';
import '../models/question.dart';

const _kProfile = 'player_profile';
const _kLeaderboard = 'global_leaderboard';
const _kBucket = 'profile-pics';

// ── Auth user provider — streams the Supabase logged-in user ─────────────────
final authUserProvider = StreamProvider<User?>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange
      .map((event) => event.session?.user);
});

// ── Display name: full_name from Google metadata or email prefix ──────────────
final authDisplayNameProvider = Provider<String>((ref) {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return '';
  final meta = user.userMetadata;
  final fullName = meta?['full_name'] as String?;
  if (fullName != null && fullName.isNotEmpty) return fullName;
  final email = user.email ?? '';
  return email.contains('@') ? email.split('@').first : email;
});

// ── Helper: get current user's email ─────────────────────────────────────────
String? _currentEmail() => Supabase.instance.client.auth.currentUser?.email;

// ── Player Notifier ───────────────────────────────────────────────────────────
class PlayerNotifier extends StateNotifier<PlayerProfile?> {
  PlayerNotifier() : super(null);

  /// Load profile: local first (instant UI), then always sync from Supabase
  Future<void> load(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('${_kProfile}_$name');

    // 1. Load local immediately so UI is never blank
    if (raw != null) {
      state = PlayerProfile.fromJson(jsonDecode(raw));
    } else {
      state = PlayerProfile.empty(name);
    }

    // 2. Always pull from Supabase using email as key
    try {
      final email = _currentEmail();
      if (email == null) return;

      final res = await Supabase.instance.client
          .from('profile')
          .select()
          .eq('email', email)
          .maybeSingle();

      if (res != null) {
        // Always use Supabase data — it's the source of truth
        final remoteProfile = PlayerProfile(
          name: (res['name'] as String?)?.isNotEmpty == true
              ? res['name']
              : name,
          xp: (res['xp'] as int?) ?? 0,
          totalScore: (res['total_score'] as int?) ?? 0,
          quizzesPleted: (res['quizzes_pleted'] as int?) ?? 0,
          currentStreak: (res['current_streak'] as int?) ?? 0,
          bestStreak: (res['best_streak'] as int?) ?? 0,
          badgeIds: List<String>.from(res['badge_ids'] ?? []),
          courseTrophies:
              Map<String, bool>.from(res['course_trophies'] ?? {}),
          lastPlayedDate:
              DateTime.tryParse(res['last_played_date'] ?? '') ??
                  DateTime.now(),
          isPremium: (res['is_premium'] as bool?) ?? false,
          // Always restore profile image from Supabase
          profileImageUrl: res['profile_image_url'] ?? res['image'],
          // Keep local path only if it still exists on device
          profileImagePath: state?.profileImagePath,
          email: email,
        );
        state = remoteProfile;
        // Save merged profile back to local cache
        await prefs.setString(
            '${_kProfile}_$name', jsonEncode(remoteProfile.toJson()));
      } else {
        // No row yet — create one with current state
        await _saveFullToSupabase();
      }
    } catch (_) {
      // Supabase unavailable — local data is the fallback
    }
  }

  Future<void> _save() async {
    if (state == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        '${_kProfile}_${state!.name}', jsonEncode(state!.toJson()));
  }

  // ── Logout ────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    if (state != null) {
      await prefs.remove('${_kProfile}_${state!.name}');
    }
    await prefs.remove('user_name');
    state = null;
  }

  // ── Create profile row in Supabase on first signup ────────────────────────
  Future<void> createProfile(String name) async {
    try {
      final email = _currentEmail();
      if (email == null) return;
      await Supabase.instance.client.from('profile').upsert(
        {'email': email, 'name': name, 'image': null},
        onConflict: 'email',
        ignoreDuplicates: true,
      );
    } catch (_) {}
  }

  // ── Upsert image/email only ───────────────────────────────────────────────
  Future<void> _saveToSupabase({String? image, String? email}) async {
    if (state == null) return;
    try {
      final userEmail = _currentEmail();
      if (userEmail == null) return;
      final data = <String, dynamic>{
        'email': userEmail,
        'name': state!.name,
      };
      if (image != null) data['image'] = image;
      if (email != null) data['email'] = email;
      await Supabase.instance.client
          .from('profile')
          .upsert(data, onConflict: 'email');
    } catch (_) {}
  }

  // ── Upsert full profile stats to Supabase ─────────────────────────────────
  Future<void> _saveFullToSupabase() async {
    if (state == null) return;
    try {
      final email = _currentEmail();
      if (email == null) return;
      final pr = state!;
      await Supabase.instance.client.from('profile').upsert({
        'email': email,          // ← primary key
        'name': pr.name,
        'xp': pr.xp,
        'total_score': pr.totalScore,
        'quizzes_pleted': pr.quizzesPleted,
        'current_streak': pr.currentStreak,
        'best_streak': pr.bestStreak,
        'badge_ids': pr.badgeIds,
        'course_trophies': pr.courseTrophies,
        'last_played_date': pr.lastPlayedDate.toIso8601String(),
        'is_premium': pr.isPremium,
        'profile_image_url': pr.profileImageUrl,
        'image': pr.profileImageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'email');   // ← upsert on email
    } catch (_) {}
  }

  Future<void> upgradeToPremium() async {
    if (state == null) return;
    state = state!.copyWith(isPremium: true);
    await _save();
    await _updateLeaderboard(state!);
    await _saveFullToSupabase();
  }

  Future<void> updateEmail(String email) async {
    if (state == null) return;
    state = state!.copyWith(email: email);
    await _save();
    await _saveToSupabase(email: email);
  }

  Future<String?> uploadProfileImage(String localPath) async {
    try {
      final supabase = Supabase.instance.client;
      final file = File(localPath);
      final ext = p.extension(localPath).isNotEmpty
          ? p.extension(localPath)
          : '.jpg';
      final safeName = (state?.name ?? 'user')
          .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')
          .toLowerCase();
      final fileName =
          '${safeName}_${DateTime.now().millisecondsSinceEpoch}$ext';
      await supabase.storage.from(_kBucket).upload(
            fileName,
            file,
            fileOptions: const FileOptions(upsert: true),
          );
      return supabase.storage.from(_kBucket).getPublicUrl(fileName);
    } catch (e) {
      return null;
    }
  }

  Future<String?> updateProfileImage(String localPath) async {
    if (state == null) return null;
    final url = await uploadProfileImage(localPath);
    if (url != null) {
      state = state!.copyWith(
        profileImagePath: localPath,
        profileImageUrl: url,
      );
      await _save();
      await _saveToSupabase(image: url);
    } else {
      state = state!.copyWith(profileImagePath: localPath);
      await _save();
    }
    return url;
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
    if (daysSinceLast == 1) {
      newStreak++;
    } else if (daysSinceLast > 1) {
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
    await _saveFullToSupabase(); // ← saves to Supabase with email as key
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
      profileImageUrl: p.profileImageUrl,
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

// ── Providers ─────────────────────────────────────────────────────────────────

final playerProvider =
    StateNotifierProvider<PlayerNotifier, PlayerProfile?>(
  (ref) => PlayerNotifier(),
);

final leaderboardProvider =
    FutureProvider<List<LeaderboardEntry>>((ref) async {
  ref.watch(playerProvider);
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_kLeaderboard);
  if (raw == null) return _seedLeaderboard(prefs);
  final list = jsonDecode(raw) as List;
  final entries = list.map((e) => LeaderboardEntry.fromJson(e)).toList();
  if (entries.isEmpty) return _seedLeaderboard(prefs);
  return entries;
});

Future<List<LeaderboardEntry>> _seedLeaderboard(
    SharedPreferences prefs) async {
  final demo = [
    LeaderboardEntry(name: 'Chidi A.', xp: 2840, totalScore: 87, level: 7, levelTitle: 'Advanced', quizzesPleted: 12, isPremium: true),
    LeaderboardEntry(name: 'Amaka O.', xp: 2210, totalScore: 73, level: 6, levelTitle: 'Skilled', quizzesPleted: 9, isPremium: true),
    LeaderboardEntry(name: 'Tunde M.', xp: 1750, totalScore: 61, level: 5, levelTitle: 'Practitioner', quizzesPleted: 8, isPremium: false),
    LeaderboardEntry(name: 'Ngozi E.', xp: 1320, totalScore: 50, level: 5, levelTitle: 'Practitioner', quizzesPleted: 6, isPremium: false),
    LeaderboardEntry(name: 'Emeka B.', xp: 980, totalScore: 40, level: 4, levelTitle: 'Apprentice', quizzesPleted: 5, isPremium: true),
    LeaderboardEntry(name: 'Fatima K.', xp: 720, totalScore: 31, level: 3, levelTitle: 'Explorer', quizzesPleted: 4, isPremium: false),
    LeaderboardEntry(name: 'Seun L.', xp: 450, totalScore: 22, level: 2, levelTitle: 'Learner', quizzesPleted: 3, isPremium: false),
    LeaderboardEntry(name: 'Bola R.', xp: 210, totalScore: 12, level: 2, levelTitle: 'Learner', quizzesPleted: 2, isPremium: false),
  ];
  await prefs.setString(
      _kLeaderboard, jsonEncode(demo.map((e) => e.toJson()).toList()));
  return demo;
}

// ── Name provider ─────────────────────────────────────────────────────────────
final nameProvider = StateProvider<String>((ref) => '');

// ── Selected course provider ──────────────────────────────────────────────────
final selectedCourseProvider = StateProvider<CourseData?>((ref) => null);

// ── Selected level provider ───────────────────────────────────────────────────
final selectedLevelProvider = StateProvider<LevelData?>((ref) => null);

// ── Quiz answers provider ─────────────────────────────────────────────────────
class QuizAnswersNotifier extends StateNotifier<Map<int, int>> {
  QuizAnswersNotifier() : super({});

  void answer(int questionId, int chosenIndex) {
    state = {...state, questionId: chosenIndex};
  }

  void reset() {
    state = {};
  }
}

final quizAnswersProvider =
    StateNotifierProvider<QuizAnswersNotifier, Map<int, int>>(
  (ref) => QuizAnswersNotifier(),
);

// ── Computed score ────────────────────────────────────────────────────────────
final scoreProvider = Provider<int>((ref) {
  final answers = ref.watch(quizAnswersProvider);
  final level = ref.watch(selectedLevelProvider);
  if (level == null) return 0;

  int correct = 0;
  for (final q in level.questions) {
    if (answers[q.id] == q.correctIndex) correct++;
  }
  return correct;
});

// ── SharedPrefs: load saved name ──────────────────────────────────────────────
final savedNameProvider = FutureProvider<String>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user != null) {
    final meta = user.userMetadata;
    final fullName = meta?['full_name'] as String?;
    if (fullName != null && fullName.isNotEmpty) return fullName;
    final email = user.email ?? '';
    return email.contains('@') ? email.split('@').first : email;
  }
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('user_name') ?? '';
});

Future<void> saveName(String name) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('user_name', name);
}

final newBadgesProvider = StateProvider<List<String>>((ref) => []);