import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../models/player.dart';
import '../providers/providers.dart';
import '../utils/theme.dart';
import 'premium_screen.dart';
import '../services/auth_service.dart';

class ProfileScreen extends ConsumerWidget {
  final VoidCallback? onDone;
  const ProfileScreen({super.key, this.onDone});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(playerProvider);
    // ✅ FIX: Always read name from loaded player profile, not nameProvider
    final name = (profile?.name?.isNotEmpty == true)
        ? profile!.name
        : ref.watch(nameProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(context, name),
              _buildProfileCard(context, ref, profile, name),
              if (profile != null) _buildStatsGrid(profile),
              if (profile != null) _buildBadgesPreview(profile),
              _buildPremiumBanner(context, profile),
              _buildCompanyCard(context),
              if (onDone != null) _buildStartButton(context),
              _buildLogoutButton(context, ref),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String name) {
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
          Text('Profile', style: GoogleFonts.poppins(
              fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildAvatar(PlayerProfile? profile, String displayName) {
    final imageUrl = profile?.profileImageUrl;
    final imagePath = profile?.profileImagePath;
    final localFile = imagePath != null ? File(imagePath) : null;
    final hasLocal = localFile != null && localFile.existsSync();

    if (imageUrl != null && imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        width: 90, height: 90,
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
            ? Image.file(localFile, fit: BoxFit.cover, width: 90, height: 90)
            : _initialsWidget(displayName),
      );
    } else if (hasLocal) {
      return Image.file(localFile, fit: BoxFit.cover, width: 90, height: 90);
    } else {
      return _initialsWidget(displayName);
    }
  }

  Widget _initialsWidget(String name) {
    return Container(
      width: 90, height: 90,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primary, AppTheme.accent],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: GoogleFonts.poppins(
              fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, WidgetRef ref,
      PlayerProfile? profile, String name) {
    final displayName = name.isNotEmpty ? name : 'Player';

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A0A3C), Color(0xFF0D1F3C)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(color: AppTheme.primary.withValues(alpha: 0.15),
              blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              GestureDetector(
                onTap: () => _pickProfileImage(
                    context, ref, profile?.name ?? displayName),
                child: Container(
                  width: 90, height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.5),
                          blurRadius: 20, offset: const Offset(0, 6)),
                    ],
                  ),
                  child: ClipOval(child: _buildAvatar(profile, displayName)),
                ),
              ),
              GestureDetector(
                onTap: () => _pickProfileImage(
                    context, ref, profile?.name ?? displayName),
                child: Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppTheme.primary, Color(0xFF9C27B0)]),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: const Color(0xFF0A0A14), width: 2),
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      color: Colors.white, size: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(displayName,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                        fontSize: 22, fontWeight: FontWeight.w800,
                        color: Colors.white)),
              ),
              if (profile?.isPremium == true) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('👑 PRO',
                      style: GoogleFonts.poppins(
                          fontSize: 10, fontWeight: FontWeight.w800,
                          color: Colors.black)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => _showEmailDialog(context, ref, profile),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: (profile?.email?.isNotEmpty == true)
                      ? Colors.greenAccent.withValues(alpha: 0.35)
                      : Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.email_rounded, size: 13,
                      color: (profile?.email?.isNotEmpty == true)
                          ? Colors.greenAccent
                          : Colors.white38),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      (profile?.email?.isNotEmpty == true)
                          ? profile!.email!
                          : 'Add email for payments',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: (profile?.email?.isNotEmpty == true)
                            ? Colors.white70
                            : Colors.white38,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.edit_rounded, size: 11,
                      color: (profile?.email?.isNotEmpty == true)
                          ? Colors.white38
                          : const Color(0xFFFFD700)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (profile != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppTheme.primary, Color(0xFF9C27B0)]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('Lv.${profile.level} · ${profile.levelTitle}',
                  style: GoogleFonts.poppins(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: Colors.white)),
            ),
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${profile.xp} XP',
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: AppTheme.primary,
                            fontWeight: FontWeight.w600)),
                    Text('${profile.xpForNextLevel} XP to Lv.${profile.level + 1}',
                        style: GoogleFonts.poppins(
                            fontSize: 11, color: Colors.white38)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: profile.levelProgress, minHeight: 8,
                    backgroundColor: Colors.white10,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.primary),
                  ),
                ),
              ],
            ),
          ] else
            Text('Complete a quiz to build your profile!',
                style: GoogleFonts.poppins(
                    fontSize: 12, color: Colors.white38)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _InfoPill(
                  icon: '📝',
                  value: '${profile?.quizzesPleted ?? 0}',
                  label: 'Quizzes'),
              _divider(),
              _InfoPill(
                  icon: '🔥',
                  value: '${profile?.currentStreak ?? 0}',
                  label: 'Streak'),
              _divider(),
              _InfoPill(
                  icon: '🏅',
                  value: '${profile?.badgeIds.length ?? 0}',
                  label: 'Badges'),
              _divider(),
              _InfoPill(
                icon: '🏆',
                value:
                    '${profile?.courseTrophies.values.where((v) => v).length ?? 0}/6',
                label: 'Trophies',
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEmailDialog(
      BuildContext context, WidgetRef ref, PlayerProfile? profile) {
    final controller = TextEditingController(text: profile?.email ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Your Email',
            style: GoogleFonts.poppins(
                fontSize: 17, fontWeight: FontWeight.w800,
                color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Used for Flutterwave payment receipts and Premium upgrades.',
                style: GoogleFonts.poppins(
                    fontSize: 12, color: Colors.white38, height: 1.5)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'you@example.com',
                hintStyle: GoogleFonts.poppins(
                    color: Colors.white24, fontSize: 14),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.1))),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.1))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: AppTheme.primary, width: 1.5)),
                prefixIcon: const Icon(Icons.email_rounded,
                    color: AppTheme.primary, size: 18),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.poppins(color: Colors.white38)),
          ),
          GestureDetector(
            onTap: () async {
              final email = controller.text.trim();
              if (email.isNotEmpty && email.contains('@')) {
                await ref.read(playerProvider.notifier).updateEmail(email);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Email saved ✅',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w600)),
                    backgroundColor: Colors.green.shade700,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ));
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('Please enter a valid email.',
                      style: GoogleFonts.poppins(color: Colors.white)),
                  backgroundColor: Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ));
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppTheme.primary, Color(0xFF9C27B0)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('Save',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickProfileImage(
      BuildContext context, WidgetRef ref, String playerName) async {
    final picker = ImagePicker();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text('Change Profile Photo',
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16)),
            const SizedBox(height: 16),
            ListTile(
              leading: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.camera_alt_rounded,
                    color: AppTheme.primary),
              ),
              title: Text('Take Photo',
                  style: GoogleFonts.poppins(
                      color: Colors.white, fontWeight: FontWeight.w600)),
              subtitle: Text('Use your camera',
                  style: GoogleFonts.poppins(
                      color: Colors.white38, fontSize: 12)),
              onTap: () async {
                Navigator.pop(context);
                final img = await picker.pickImage(
                    source: ImageSource.camera, imageQuality: 85);
                if (img != null && context.mounted) {
                  await _saveAndUpload(img.path, playerName, ref, context);
                }
              },
            ),
            ListTile(
              leading: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.photo_library_rounded,
                    color: AppTheme.accent),
              ),
              title: Text('Choose from Gallery',
                  style: GoogleFonts.poppins(
                      color: Colors.white, fontWeight: FontWeight.w600)),
              subtitle: Text('Pick from your photos',
                  style: GoogleFonts.poppins(
                      color: Colors.white38, fontSize: 12)),
              onTap: () async {
                Navigator.pop(context);
                final img = await picker.pickImage(
                    source: ImageSource.gallery, imageQuality: 85);
                if (img != null && context.mounted) {
                  await _saveAndUpload(img.path, playerName, ref, context);
                }
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _saveAndUpload(String tempPath, String playerName,
      WidgetRef ref, BuildContext context) async {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const SizedBox(
              width: 18, height: 18,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2)),
          const SizedBox(width: 12),
          Text('Uploading photo...',
              style: GoogleFonts.poppins(color: Colors.white)),
        ]),
        backgroundColor: AppTheme.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }

    try {
      final url = await ref
          .read(playerProvider.notifier)
          .updateProfileImage(tempPath);

      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            url != null
                ? 'Profile photo saved to cloud! ☁️📸'
                : 'Saved locally (check connection)',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w600),
          ),
          backgroundColor: url != null
              ? Colors.green.shade700
              : Colors.orange.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not save photo. Try again.',
              style: GoogleFonts.poppins(color: Colors.white)),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  Widget _divider() => Container(
      width: 1,
      height: 36,
      color: Colors.white.withValues(alpha: 0.08));

  Widget _buildStatsGrid(PlayerProfile profile) {
    final pct = profile.quizzesPleted > 0
        ? ((profile.totalScore / (profile.quizzesPleted * 10)) * 100).round()
        : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Statistics',
              style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.2,
            children: [
              _StatTile('⚡', 'Total XP', '${profile.xp}', AppTheme.primary),
              _StatTile('🎯', 'Avg Score', '$pct%',
                  const Color(0xFF00E5FF)),
              _StatTile('🔥', 'Best Streak', '${profile.bestStreak} days',
                  const Color(0xFFFF6B35)),
              _StatTile('📊', 'Total Correct', '${profile.totalScore}',
                  const Color(0xFF69FF80)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBadgesPreview(PlayerProfile profile) {
    final earned =
        allBadges.where((b) => profile.badgeIds.contains(b.id)).toList();
    if (earned.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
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
              Text('🏅 Earned Badges',
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              Text('${earned.length}/${allBadges.length}',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: Colors.white38)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: earned
                .map((b) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: b.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: b.color.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(b.emoji,
                              style: const TextStyle(fontSize: 14)),
                          const SizedBox(width: 5),
                          Text(b.title,
                              style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: b.color)),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumBanner(BuildContext context, PlayerProfile? profile) {
    final isPremium = profile?.isPremium ?? false;
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const PremiumScreen())),
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: isPremium
              ? const LinearGradient(
                  colors: [Color(0xFF2D1B00), Color(0xFF1A1200)])
              : const LinearGradient(
                  colors: [Color(0xFF1A0A3C), Color(0xFF0D1F3C)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPremium
                ? const Color(0xFFFFD700).withValues(alpha: 0.5)
                : AppTheme.primary.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 50, height: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(
                  child: Text('👑', style: TextStyle(fontSize: 26))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isPremium ? 'Premium Member ✅' : 'Upgrade to Premium',
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isPremium
                            ? const Color(0xFFFFD700)
                            : Colors.white),
                  ),
                  Text(
                    isPremium
                        ? 'You earn 1.5× XP & compete for ₦5k prizes'
                        : 'Win up to ₦5,000 cash · 1.5× XP boost',
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: Colors.white38),
                  ),
                ],
              ),
            ),
            if (!isPremium)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('Get Pro',
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.black)),
              )
            else
              const Icon(Icons.verified_rounded,
                  color: Color(0xFFFFD700), size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanyCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [Color(0xFF1A0A3C), Color(0xFF0A1A3C)]),
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppTheme.primary, AppTheme.accent]),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 6))
                    ],
                  ),
                  child: const Center(
                      child: Text('⚡', style: TextStyle(fontSize: 32))),
                ),
                const SizedBox(height: 12),
                Text('AOI TECH',
                    style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 3)),
                Text('Advancing Online Intelligence',
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppTheme.accent,
                        letterSpacing: 1)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _CompanyRow(Icons.location_on_rounded, 'Lagos, Nigeria 🇳🇬'),
                _CompanyRow(Icons.category_rounded, 'EdTech · Mobile · AI'),
                _CompanyRow(Icons.rocket_launch_rounded,
                    'Building tools that empower learners'),
                _CompanyRow(Icons.email_rounded, 'hello@aoitech.ng'),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.15)),
                  ),
                  child: Text(
                    '"SkillQuest is built to make tech learning competitive, fun and rewarding for every African learner."',
                    style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.white60,
                        fontStyle: FontStyle.italic,
                        height: 1.6),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _versionTile('v1.0.0', 'App Version'),
                    const SizedBox(width: 10),
                    _versionTile('2025', 'Founded'),
                    const SizedBox(width: 10),
                    _versionTile('300+', 'Questions'),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Text('© 2025 AOI TECH · Made with ❤️ in Lagos',
                style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.white24),
                textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  Widget _buildStartButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: GestureDetector(
        onTap: onDone,
        child: Container(
          width: double.infinity, height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppTheme.primary, Color(0xFF9C27B0)]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 6)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.rocket_launch_rounded,
                  color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Text('Start Quiz 🚀',
                  style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: GestureDetector(
        onTap: () => _confirmLogout(context, ref),
        child: Container(
          width: double.infinity, height: 52,
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout_rounded,
                  color: Colors.redAccent, size: 20),
              const SizedBox(width: 10),
              Text('Log Out',
                  style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.redAccent)),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.poppins(color: Colors.white38)),
          ),
          GestureDetector(
            onTap: () async {
              Navigator.pop(context);
              await AuthService().signOut();
              // StreamBuilder in main.dart handles redirect to LoginScreen automatically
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

  Widget _versionTile(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          children: [
            Text(value,
                style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 10, color: Colors.white38)),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String icon, value, label;
  const _InfoPill(
      {required this.icon, required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 3),
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
        Text(label,
            style:
                GoogleFonts.poppins(fontSize: 10, color: Colors.white38)),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String emoji, label, value;
  final Color color;
  const _StatTile(this.emoji, this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value,
                    style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: color)),
                Text(label,
                    style: GoogleFonts.poppins(
                        fontSize: 10, color: Colors.white38)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _CompanyRow(this.icon, this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary, size: 18),
          const SizedBox(width: 12),
          Text(text,
              style: GoogleFonts.poppins(
                  fontSize: 13, color: Colors.white70)),
        ],
      ),
    );
  }
}