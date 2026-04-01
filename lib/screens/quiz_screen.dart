import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/courses.dart';
import '../providers/providers.dart';
import '../utils/theme.dart';
import '../services/auth_service.dart';
import 'results_screen.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  int? _selectedOption;
  bool _answered = false;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  // ── Timer ─────────────────────────────────────────────────────────────────
  static const _timerSeconds = 10;
  int _timeLeft = _timerSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeInOut);
    _fadeCtrl.forward();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _timeLeft = _timerSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_answered) { t.cancel(); return; }
      if (_timeLeft <= 1) {
        t.cancel();
        _onTimeout();
      } else {
        setState(() => _timeLeft--);
      }
    });
  }

  void _onTimeout() {
    if (_answered) return;
    final level = ref.read(selectedLevelProvider)!;
    final question = level.questions[_currentIndex];
    // Record wrong answer (-1 means timed out / no answer)
    ref.read(quizAnswersProvider.notifier).answer(question.id, -1);
    setState(() {
      _answered = true;
      _selectedOption = null;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _selectOption(int index) {
    if (_answered) return;
    _timer?.cancel();
    setState(() {
      _selectedOption = index;
      _answered = true;
    });
    final level = ref.read(selectedLevelProvider)!;
    final question = level.questions[_currentIndex];
    ref.read(quizAnswersProvider.notifier).answer(question.id, index);
  }

  Future<void> _next(int totalQuestions) async {
    if (_currentIndex < totalQuestions - 1) {
      await _fadeCtrl.reverse();
      setState(() {
        _currentIndex++;
        _selectedOption = null;
        _answered = false;
      });
      _fadeCtrl.forward();
      _startTimer();
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ResultsScreen()),
      );
    }
  }

  Future<bool> _onWillPop() async {
    _timer?.cancel();
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Leave Quiz?',
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        content: Text('Your progress will be lost.',
            style: GoogleFonts.poppins(color: Colors.white60)),
        actions: [
          TextButton(
            onPressed: () { Navigator.pop(context, false); _startTimer(); },
            child: Text('Stay', style: GoogleFonts.poppins(color: AppTheme.accent)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Leave', style: GoogleFonts.poppins(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  
  Future<void> _onLogout() async {
    _timer?.cancel();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Logout?',
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        content: Text('You will be signed out of your account.',
            style: GoogleFonts.poppins(color: Colors.white60)),
        actions: [
          TextButton(
            onPressed: () { Navigator.pop(context, false); _startTimer(); },
            child: Text('Cancel', style: GoogleFonts.poppins(color: AppTheme.accent)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Logout', style: GoogleFonts.poppins(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await AuthService().signOut();
      // StreamBuilder in main.dart handles redirect to LoginScreen automatically
    }
  }

  Color get _timerColor {
    if (_timeLeft > 15) return Colors.greenAccent;
    if (_timeLeft > 8) return const Color(0xFFFFB347);
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(selectedCourseProvider);
    final level = ref.watch(selectedLevelProvider);
    if (course == null || level == null) return const SizedBox.shrink();

    final questions = level.questions;
    final question = questions[_currentIndex];
    final total = questions.length;
    final progress = (_currentIndex + 1) / total;
    final timerProgress = _timeLeft / _timerSeconds;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(course.name,
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
              Text('Level ${level.level} · ${level.label}',
                  style: GoogleFonts.poppins(fontSize: 11, color: level.color, fontWeight: FontWeight.w600)),
            ],
          ),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () async {
              if (await _onWillPop()) Navigator.pop(context);
            },
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Logout',
              onPressed: _onLogout,
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white12,
              color: AppTheme.primary,
              minHeight: 4,
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Top row: counter + timer ──────────────────────
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
                              ),
                              child: Text('Q ${_currentIndex + 1} of $total',
                                  style: GoogleFonts.poppins(
                                    color: AppTheme.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                            // Timer circle
                            if (!_answered)
                              _TimerWidget(
                                timeLeft: _timeLeft,
                                progress: timerProgress,
                                color: _timerColor,
                              )
                            else if (_selectedOption == question.correctIndex)
                              _badge('Correct!', Colors.greenAccent, Icons.check_circle_rounded)
                            else if (_selectedOption == null)
                              _badge('Time\'s Up!', Colors.orangeAccent, Icons.timer_off_rounded)
                            else
                              _badge('Incorrect', Colors.redAccent, Icons.cancel_rounded),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Question card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppTheme.cardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 20, offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Text(question.text,
                              style: GoogleFonts.poppins(
                                fontSize: 18, fontWeight: FontWeight.w600,
                                color: Colors.white, height: 1.5)),
                        ),
                        const SizedBox(height: 20),
                        // Options
                        ...List.generate(
                          question.options.length,
                          (i) => _OptionCard(
                            text: question.options[i],
                            index: i,
                            selected: _selectedOption == i,
                            answered: _answered,
                            isCorrect: i == question.correctIndex,
                            onTap: () => _selectOption(i),
                          ),
                        ),
                        // Explanation
                        if (_answered && _selectedOption != question.correctIndex)
                          _ExplanationBox(explanation: question.explanation),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ),
              if (_answered)
                _BottomButton(
                  label: _currentIndex < total - 1 ? 'Next Question' : 'See Results',
                  icon: _currentIndex < total - 1
                      ? Icons.arrow_forward_rounded
                      : Icons.emoji_events_rounded,
                  onTap: () => _next(total),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(label, style: GoogleFonts.poppins(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ── Timer widget ──────────────────────────────────────────────────────────────
class _TimerWidget extends StatelessWidget {
  final int timeLeft;
  final double progress;
  final Color color;
  const _TimerWidget({required this.timeLeft, required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: progress + 0.001, end: progress),
            duration: const Duration(milliseconds: 900),
            builder: (_, val, __) => CircularProgressIndicator(
              value: val,
              strokeWidth: 4,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          Text(
            '$timeLeft',
            style: GoogleFonts.poppins(
              color: color, fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

// ── Option card ───────────────────────────────────────────────────────────────
class _OptionCard extends StatelessWidget {
  final String text;
  final int index;
  final bool selected, answered, isCorrect;
  final VoidCallback onTap;

  const _OptionCard({
    required this.text, required this.index, required this.selected,
    required this.answered, required this.isCorrect, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final labels = ['A', 'B', 'C', 'D'];
    Color borderColor = Colors.white.withValues(alpha: 0.08);
    Color bgColor = AppTheme.cardBg;
    Color labelBg = Colors.white.withValues(alpha: 0.06);
    Color labelColor = Colors.white38;

    if (answered) {
      if (isCorrect) {
        borderColor = Colors.greenAccent;
        bgColor = Colors.greenAccent.withValues(alpha: 0.08);
        labelBg = Colors.greenAccent.withValues(alpha: 0.2);
        labelColor = Colors.greenAccent;
      } else if (selected) {
        borderColor = Colors.redAccent;
        bgColor = Colors.redAccent.withValues(alpha: 0.08);
        labelBg = Colors.redAccent.withValues(alpha: 0.2);
        labelColor = Colors.redAccent;
      }
    } else if (selected) {
      borderColor = AppTheme.primary;
      bgColor = AppTheme.primary.withValues(alpha: 0.12);
      labelBg = AppTheme.primary.withValues(alpha: 0.3);
      labelColor = AppTheme.primary;
    }

    return GestureDetector(
      onTap: answered ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 32, height: 32,
              decoration: BoxDecoration(color: labelBg, borderRadius: BorderRadius.circular(10)),
              child: Center(
                child: Text(labels[index],
                    style: GoogleFonts.poppins(
                        color: labelColor, fontWeight: FontWeight.w700, fontSize: 14)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(text,
                  style: GoogleFonts.poppins(
                    color: answered && isCorrect ? Colors.greenAccent
                        : answered && selected ? Colors.redAccent
                        : Colors.white,
                    fontSize: 14, fontWeight: FontWeight.w500)),
            ),
            if (answered && isCorrect)
              const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 20),
            if (answered && selected && !isCorrect)
              const Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 20),
          ],
        ),
      ),
    );
  }
}

class _ExplanationBox extends StatelessWidget {
  final String explanation;
  const _ExplanationBox({required this.explanation});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.accent.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: AppTheme.accent, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(explanation,
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13, height: 1.5)),
          ),
        ],
      ),
    );
  }
}

class _BottomButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _BottomButton({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.bg,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity, height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppTheme.primary, Color(0xFF9C27B0)]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: AppTheme.primary.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              Icon(icon, color: Colors.white, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}