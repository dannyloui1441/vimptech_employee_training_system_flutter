/// Assessment Engine Models
///
/// Pure data models for the assessment system.
/// No UI dependencies — safe to import from service and screen layers.

// ─────────────────────────────────────────────────────────────────────────────
// AssessmentState
// ─────────────────────────────────────────────────────────────────────────────

/// Tracks the overall assessment history for one module across all attempts.
class AssessmentState {
  final String moduleId;
  int totalAttempts;
  bool hasPassed;
  final List<AssessmentAttempt> attempts;

  AssessmentState({
    required this.moduleId,
    this.totalAttempts = 0,
    this.hasPassed = false,
    List<AssessmentAttempt>? attempts,
  }) : attempts = attempts ?? [];
}

// ─────────────────────────────────────────────────────────────────────────────
// AssessmentAttempt
// ─────────────────────────────────────────────────────────────────────────────

/// A single sit-through of an assessment — holds the questions shown,
/// the user's answers, and the evaluated result.
class AssessmentAttempt {
  final int attemptNumber;
  final DateTime attemptedAt;

  /// The randomised question set presented for this attempt (10 questions).
  final List<QuestionInstance> questions;

  /// Maps question [id] → selected answer key (e.g. "B").
  final Map<String, String> userAnswers;

  int score;
  double percentage;
  bool passed;

  AssessmentAttempt({
    required this.attemptNumber,
    required this.attemptedAt,
    required this.questions,
    Map<String, String>? userAnswers,
    this.score = 0,
    this.percentage = 0,
    this.passed = false,
  }) : userAnswers = userAnswers ?? {};
}

// ─────────────────────────────────────────────────────────────────────────────
// QuestionInstance
// ─────────────────────────────────────────────────────────────────────────────

/// A single question as presented to the user — options are already shuffled.
/// [correctAnswer] holds the shuffled key (e.g. "C") so evaluation is simple.
class QuestionInstance {
  final String id;
  final String question;

  /// Options with shuffled keys, e.g. {"A": "Dart", "B": "Java", ...}
  final Map<String, String> shuffledOptions;

  /// The key in [shuffledOptions] whose value is the correct answer.
  final String correctAnswer;

  final String explanation;

  QuestionInstance({
    required this.id,
    required this.question,
    required this.shuffledOptions,
    required this.correctAnswer,
    required this.explanation,
  });
}
