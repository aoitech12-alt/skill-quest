import 'dart:math';
import '../models/question.dart';

/// Shuffles the answer options of a [Question] randomly,
/// updating [correctIndex] to match the new position of the correct answer.
Question shuffleOptions(Question q, {Random? random}) {
  final rng = random ?? Random();
  final options = List<String>.from(q.options);
  final correctAnswer = options[q.correctIndex];

  options.shuffle(rng);

  return Question(
    id: q.id,
    text: q.text,
    options: options,
    correctIndex: options.indexOf(correctAnswer),
    explanation: q.explanation,
  );
}

/// Shuffles both the order of [questions] and each question's options.
List<Question> shuffleQuestions(List<Question> questions, {bool shuffleOrder = true}) {
  final rng = Random();
  final shuffled = questions.map((q) => shuffleOptions(q, random: rng)).toList();
  if (shuffleOrder) shuffled.shuffle(rng);
  return shuffled;
}