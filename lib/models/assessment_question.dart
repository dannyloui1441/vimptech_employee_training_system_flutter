/// Assessment Question Model
///
/// Represents a single MCQ question in an assessment.
class AssessmentQuestion {
  final String id;
  final String questionText;
  final Map<String, String> options; // A, B, C, D -> option text
  final String correctAnswer; // A, B, C, or D

  const AssessmentQuestion({
    required this.id,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
  });

  /// Creates AssessmentQuestion from JSON
  factory AssessmentQuestion.fromJson(Map<String, dynamic> json) {
    return AssessmentQuestion(
      id: json['id'] ?? '',
      questionText: json['questionText'] ?? '',
      options: Map<String, String>.from(json['options'] ?? {}),
      correctAnswer: json['correctAnswer'] ?? '',
    );
  }

  /// Converts AssessmentQuestion to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'questionText': questionText,
      'options': options,
      'correctAnswer': correctAnswer,
    };
  }

  /// Checks if the given answer is correct
  bool isCorrect(String answer) {
    return answer.toUpperCase() == correctAnswer.toUpperCase();
  }
}
