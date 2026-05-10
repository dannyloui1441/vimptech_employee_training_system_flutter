import 'assessment_question.dart';

/// Assessment Model
///
/// Represents an assessment for a training module.
class Assessment {
  final String id;
  final String moduleId;
  final List<AssessmentQuestion> questions;
  final double passingPercentage;

  const Assessment({
    required this.id,
    required this.moduleId,
    required this.questions,
    this.passingPercentage = 75.0,
  });

  /// Creates Assessment from JSON
  factory Assessment.fromJson(Map<String, dynamic> json) {
    final questionsJson = json['questions'] as List<dynamic>? ?? [];
    return Assessment(
      id: json['id'] ?? '',
      moduleId: json['moduleId'] ?? '',
      questions: questionsJson
          .map((q) => AssessmentQuestion.fromJson(q as Map<String, dynamic>))
          .toList(),
      passingPercentage: (json['passingPercentage'] ?? 75.0).toDouble(),
    );
  }

  /// Converts Assessment to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'moduleId': moduleId,
      'questions': questions.map((q) => q.toJson()).toList(),
      'passingPercentage': passingPercentage,
    };
  }

  /// Gets the total number of questions
  int get totalQuestions => questions.length;
}
