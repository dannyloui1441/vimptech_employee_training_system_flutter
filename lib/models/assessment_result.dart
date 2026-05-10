/// Assessment Result Model
///
/// Stores the result of a completed assessment.
class AssessmentResult {
  final String moduleId;
  final int totalQuestions;
  final int correctAnswers;
  final double percentage;
  final bool passed;

  const AssessmentResult({
    required this.moduleId,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.percentage,
    required this.passed,
  });

  /// Creates AssessmentResult from JSON
  factory AssessmentResult.fromJson(Map<String, dynamic> json) {
    return AssessmentResult(
      moduleId: json['moduleId'] ?? '',
      totalQuestions: json['totalQuestions'] ?? 0,
      correctAnswers: json['correctAnswers'] ?? 0,
      percentage: (json['percentage'] ?? 0.0).toDouble(),
      passed: json['passed'] ?? false,
    );
  }

  /// Converts AssessmentResult to JSON
  Map<String, dynamic> toJson() {
    return {
      'moduleId': moduleId,
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'percentage': percentage,
      'passed': passed,
    };
  }

  /// Creates a result from evaluation
  factory AssessmentResult.evaluate({
    required String moduleId,
    required int totalQuestions,
    required int correctAnswers,
    double passingPercentage = 75.0,
  }) {
    final percentage =
        totalQuestions > 0 ? (correctAnswers / totalQuestions * 100) : 0.0;
    return AssessmentResult(
      moduleId: moduleId,
      totalQuestions: totalQuestions,
      correctAnswers: correctAnswers,
      percentage: percentage,
      passed: percentage >= passingPercentage,
    );
  }

  /// Gets the score as a formatted string
  String get scoreText => '$correctAnswers / $totalQuestions';

  /// Gets the percentage as a formatted string
  String get percentageText => '${percentage.toStringAsFixed(1)}%';
}
