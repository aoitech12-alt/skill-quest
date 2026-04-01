import 'package:flutter/material.dart';
import 'questions_uiux.dart';
import 'questions_frontend.dart';
import 'questions_backend.dart';
import 'questions_data.dart';
import 'questions_mobile.dart';
import 'questions_cyber.dart';
import '../models/question.dart';

// ── Level metadata ─────────────────────────────────────────────────────────────
class LevelData {
  final int level;
  final String label;
  final List<Question> questions;

  const LevelData({
    required this.level,
    required this.label,
    required this.questions,
  });

  bool get isPremium => level >= 3;

  Color get color {
    switch (level) {
      case 1: return const Color(0xFF69FF80);
      case 2: return const Color(0xFF00E5FF);
      case 3: return const Color(0xFFFFD700);
      case 4: return const Color(0xFFFF8C00);
      case 5: return const Color(0xFFFF4444);
      default: return Colors.white54;
    }
  }

  String get emoji {
    switch (level) {
      case 1: return '🌱';
      case 2: return '⚡';
      case 3: return '🔥';
      case 4: return '💎';
      case 5: return '👑';
      default: return '⭐';
    }
  }
}

// ── Course model ───────────────────────────────────────────────────────────────
class CourseData {
  final String id;
  final String name;
  final String tagline;
  final IconData icon;
  final List<Color> gradient;
  final List<LevelData> levels;

  const CourseData({
    required this.id,
    required this.name,
    required this.tagline,
    required this.icon,
    required this.gradient,
    required this.levels,
  });

  // Backward-compat: default to level 1 questions
  List<Question> get questions => levels[0].questions;
}

final List<CourseData> allCourses = [
  CourseData(
    id: 'uiux',
    name: 'UI/UX Design',
    tagline: 'Design that delights users',
    icon: Icons.design_services_rounded,
    gradient: [const Color(0xFF6A0DAD), const Color(0xFF00C9FF)],
    levels: uiuxLevels,
  ),
  CourseData(
    id: 'frontend',
    name: 'Frontend Dev',
    tagline: 'Build beautiful web interfaces',
    icon: Icons.code_rounded,
    gradient: [const Color(0xFF0D47A1), const Color(0xFF00E5FF)],
    levels: frontendLevels,
  ),
  CourseData(
    id: 'backend',
    name: 'Backend Dev',
    tagline: 'Power the server side',
    icon: Icons.dns_rounded,
    gradient: [const Color(0xFF1B5E20), const Color(0xFF69FF47)],
    levels: backendLevels,
  ),
  CourseData(
    id: 'data',
    name: 'Data Analysis',
    tagline: 'Turn data into insights',
    icon: Icons.bar_chart_rounded,
    gradient: [const Color(0xFFE65100), const Color(0xFFFFD740)],
    levels: dataLevels,
  ),
  CourseData(
    id: 'mobile',
    name: 'Mobile Dev',
    tagline: 'Flutter & React Native',
    icon: Icons.phone_android_rounded,
    gradient: [const Color(0xFF4A148C), const Color(0xFFFF6D00)],
    levels: mobileLevels,
  ),
  CourseData(
    id: 'cyber',
    name: 'Cyber Security',
    tagline: 'Defend the digital world',
    icon: Icons.shield_rounded,
    gradient: [const Color(0xFFB71C1C), const Color(0xFFFF6F00)],
    levels: cyberLevels,
  ),
];
