/// IMPORTANT:
/// This notifier is ONLY for temporary in-session assessment review data.
/// Do NOT use for progress, completion, or unlock logic.
/// Backend (SubjectService) is the single source of truth.

import 'package:flutter/foundation.dart';

/// Stored Question Data
///
/// Holds question data for review screen.
class StoredQuestionData {
  final String questionId;
  final String questionText;
  final Map<String, String> options;
  final String selectedOption;

  StoredQuestionData({
    required this.questionId,
    required this.questionText,
    required this.options,
    required this.selectedOption,
  });
}

/// Stored Assessment Result
///
/// Holds the full assessment result data for display on Assessment tab.
class StoredAssessmentResult {
  final int score;
  final int total;
  final double percentage;
  final List<StoredQuestionData> questions;

  StoredAssessmentResult({
    required this.score,
    required this.total,
    required this.percentage,
    required this.questions,
  });
}

/// Training Progress Notifier (SLIM)
///
/// Only stores in-session assessment results for the Assessment tab's
/// "Review" flow.  ALL progress / completion / unlock logic now comes
/// exclusively from the backend via SubjectService.
class TrainingProgressNotifier extends ChangeNotifier {
  // Singleton instance
  static final TrainingProgressNotifier _instance =
      TrainingProgressNotifier._internal();
  factory TrainingProgressNotifier() => _instance;
  TrainingProgressNotifier._internal();

  // Track passed assessments with full result data (in-session cache)
  final Map<String, StoredAssessmentResult> _passedAssessments = {};

  /// Checks if assessment is passed for a module (in-session)
  bool hasLocalAssessmentResult(String moduleId) {
    return _passedAssessments.containsKey(moduleId);
  }

  /// Gets the full assessment result (in-session)
  StoredAssessmentResult? getAssessmentResult(String moduleId) {
    return _passedAssessments[moduleId];
  }

  /// Marks an assessment as passed with full result (in-session cache).
  /// This is still needed because the assessment review screen needs
  /// question-level detail that the backend subjects API doesn't return.
  void markAssessmentPassed(
    String moduleId, {
    required int score,
    required int total,
    required double percentage,
    required List<StoredQuestionData> questions,
  }) {
    _passedAssessments[moduleId] = StoredAssessmentResult(
      score: score,
      total: total,
      percentage: percentage,
      questions: questions,
    );
    notifyListeners();
  }

  /// Refreshes all listeners (useful after SubjectService.loadSubjects)
  void refresh() {
    notifyListeners();
  }
}
