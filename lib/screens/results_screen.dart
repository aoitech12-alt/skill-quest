import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/courses.dart';
import '../models/player.dart';
import '../providers/providers.dart';
import '../utils/theme.dart';
import 'home_screen.dart';
import 'rewards_screen.dart';

class ResultsScreen extends ConsumerStatefulWidget {
  const ResultsScreen({super.key});

  @override
  ConsumerState<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends ConsumerState<ResultsScreen>
    with TickerProviderStateMixin {
  late ConfettiController _confetti;
  late AnimationController _scoreCtrl;
  late Animation<double> _scoreAnim;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 4));
    _scoreCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _scoreAnim = CurvedAnimation(parent: _scoreCtrl, curve: Curves.easeOut);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final score = ref.read(scoreProvider);
      final course = ref.read(selectedCourseProvider);
      final level = ref.read(selectedLevelProvider);
      final total = level?.questions.length ?? 10;
      final name = ref.read(nameProvider);

      if (ref.read(playerProvider) == null && name.isNotEmpty) {
        await ref.read(playerProvider.notifier).load(name);
      }

      if (course != null && name.isNotEmpty) {
        final newBadges = await ref.read(playerProvider.notifier).recordQuiz(
          courseId: course.id,
          score: score,
          total: total,
        );
        if (newBadges.isNotEmpty && mounted) {
          _showBadgeDialog(newBadges);
        }
      }

      _scoreCtrl.forward();
      if (score / total >= 0.7) {
        _confetti.play();
      }
    });
  }

  @override
  void dispose() {
    _confetti.dispose();
    _scoreCtrl.dispose();
    super.dispose();
  }

  Color _scoreColor(int score, int total) {
    final pct = score / total;
    if (pct >= 0.7) return Colors.greenAccent;
    if (pct >= 0.5) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  String _scoreMessage(int score, int total) {
    final pct = score / total;
    if (pct >= 0.9) return 'Outstanding! 🏆';
    if (pct >= 0.7) return 'Great job! 🎉';
    if (pct >= 0.5) return 'Good effort! 💪';
    return 'Keep learning! 📚';
  }

  void _showBadgeDialog(List<String> badgeIds) {
    final badges = allBadges.where((b) => badgeIds.contains(b.id)).toList();
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '🎉 New Badge${badges.length > 1 ? 's' : ''} Earned!',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: badges.map((b) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(b.emoji, style: const TextStyle(fontSize: 40)),
                    const SizedBox(height: 6),
                    Text(b.title,
                        style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: b.color)),
                    Text(b.description,
                        style: GoogleFonts.poppins(
                            fontSize: 10, color: Colors.white38),
                        textAlign: TextAlign.center),
                  ],
                )).toList(),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Awesome!',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final score = ref.watch(scoreProvider);
    final course = ref.watch(selectedCourseProvider);
    final level = ref.watch(selectedLevelProvider);
    final name = ref.watch(nameProvider);
    final answers = ref.watch(quizAnswersProvider);

    if (course == null || level == null) return const SizedBox.shrink();

    final questions = level.questions;
    final total = questions.length;
    final incorrect = total - score;
    final color = _scoreColor(score, total);

    return Scaffold(
      body: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirection: pi / 2,
              emissionFrequency: 0.08,
              numberOfParticles: 20,
              gravity: 0.3,
              colors: const [
                AppTheme.primary,
                AppTheme.accent,
                Colors.pinkAccent,
                Colors.yellowAccent,
                Colors.greenAccent,
              ],
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    child: Column(
                      children: [
                        _buildHeader(name, score, total, color),
                        const SizedBox(height: 16),
                        _buildStats(score, incorrect, total, color),
                        const SizedBox(height: 14),
                        _buildXpSummary(score, total),
                        const SizedBox(height: 16),
                        _buildReview(questions, answers),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                _buildActions(score, total, name, course.name),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String name, int score, int total, Color color) {
    return Column(
      children: [
        Text(
          name.isNotEmpty ? 'Nice work, $name! 🎉' : 'Quiz Complete! 🎉',
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          _scoreMessage(score, total),
          style: GoogleFonts.poppins(fontSize: 15, color: Colors.white54),
        ),
        const SizedBox(height: 28),
        AnimatedBuilder(
          animation: _scoreAnim,
          builder: (_, __) {
            final displayScore = (score * _scoreAnim.value).round();
            return SizedBox(
              width: 140,
              height: 140,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: _scoreAnim.value * score / total,
                      strokeWidth: 10,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$displayScore',
                        style: GoogleFonts.poppins(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          color: color,
                          height: 1,
                        ),
                      ),
                      Text(
                        'out of $total',
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: Colors.white38),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStats(int score, int incorrect, int total, Color color) {
    final pct = ((score / total) * 100).round();
    return Row(
      children: [
        _StatCard(
          label: 'Correct',
          value: '$score',
          icon: Icons.check_circle_rounded,
          color: Colors.greenAccent,
        ),
        const SizedBox(width: 12),
        _StatCard(
          label: 'Incorrect',
          value: '$incorrect',
          icon: Icons.cancel_rounded,
          color: Colors.redAccent,
        ),
        const SizedBox(width: 12),
        _StatCard(
          label: 'Score',
          value: '$pct%',
          icon: Icons.percent_rounded,
          color: color,
        ),
      ],
    );
  }

  Widget _buildXpSummary(int score, int total) {
    final earnedXp = score * 10 +
        (score == total ? 50 : 0) +
        (score / total >= 0.8 ? 20 : 0);
    final profile = ref.watch(playerProvider);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Text('⚡', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '+$earnedXp XP earned this quiz',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                if (profile != null)
                  Text(
                    'Total: ${profile.xp} XP · Lv.${profile.level} ${profile.levelTitle}',
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: Colors.white38),
                  ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RewardsScreen()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'View',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReview(List questions, Map<int, int> answers) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Review',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        ...questions.map((q) {
          final chosen = answers[q.id];
          final isCorrect = chosen == q.correctIndex;
          return _ReviewItem(
            question: q,
            chosenIndex: chosen,
            isCorrect: isCorrect,
          );
        }),
      ],
    );
  }

  Widget _buildActions(int score, int total, String name, String courseName) {
    return Container(
      color: AppTheme.bg,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const HomeScreen()),
                (_) => false,
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white70,
                side: const BorderSide(color: Colors.white24),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text('Home', style: GoogleFonts.poppins(fontSize: 14)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              onPressed: () {
                ref.read(quizAnswersProvider.notifier).reset();
                Navigator.pop(context);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.accent,
                side: BorderSide(color: AppTheme.accent.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text('Retake', style: GoogleFonts.poppins(fontSize: 14)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                final text =
                    'I scored $score/$total in $courseName on SkillQuest! 🚀\n'
                    'Try SkillQuest by AOI TECH – test your tech skills!';
                Clipboard.setData(ClipboardData(text: text));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Score copied to clipboard!',
                        style: GoogleFonts.poppins()),
                    backgroundColor: AppTheme.primary,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text('Share', style: GoogleFonts.poppins(fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Reusable widgets ──────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.poppins(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.white38)),
          ],
        ),
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  final dynamic question;
  final int? chosenIndex;
  final bool isCorrect;

  const _ReviewItem({
    required this.question,
    required this.chosenIndex,
    required this.isCorrect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCorrect
              ? Colors.greenAccent.withValues(alpha: 0.2)
              : Colors.redAccent.withValues(alpha: 0.2),
        ),
      ),
      child: ExpansionTile(
        initiallyExpanded: !isCorrect,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Icon(
          isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
          color: isCorrect ? Colors.greenAccent : Colors.redAccent,
          size: 22,
        ),
        title: Text(
          question.text,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        iconColor: Colors.white38,
        collapsedIconColor: Colors.white38,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isCorrect && chosenIndex != null) ...[
                  _answerRow(
                    'Your answer: ${question.options[chosenIndex!]}',
                    Colors.redAccent,
                    Icons.close_rounded,
                  ),
                  const SizedBox(height: 6),
                ],
                _answerRow(
                  'Correct: ${question.options[question.correctIndex]}',
                  Colors.greenAccent,
                  Icons.check_rounded,
                ),
                if (!isCorrect) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.accent.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppTheme.accent.withValues(alpha: 0.15)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lightbulb_outline_rounded,
                            color: AppTheme.accent, size: 15),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            question.explanation,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.white60,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _answerRow(String text, Color color, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 15),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: color.withValues(alpha: 0.9),
            ),
          ),
        ),
      ],
    );
  }
}