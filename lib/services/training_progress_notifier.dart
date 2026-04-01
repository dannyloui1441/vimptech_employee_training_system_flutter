import 'package:flutter/foundation.dart';
import '../models/video_progress.dart';
import 'video_progress_service.dart';
import 'assessment_unlock_service.dart';

/// Module Status Enum
enum ModuleStatus {
  pending, // progress < 100%
  assessmentPending, // progress == 100%, assessment not completed
  completed, // progress == 100% AND assessment completed
}

/// Assessment Status Enum
enum AssessmentStatus {
  locked, // progress < 100%
  unlocked, // progress == 100%, assessment not completed
  completed, // assessment completed
}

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

/// Training Progress Notifier
///
/// Central state manager for module and assessment progress.
/// Extends ChangeNotifier to notify all listening screens when state changes.
/// This ensures UI stays synchronized across all tabs.
class TrainingProgressNotifier extends ChangeNotifier {
  // Singleton instance
  static final TrainingProgressNotifier _instance =
      TrainingProgressNotifier._internal();
  factory TrainingProgressNotifier() => _instance;
  TrainingProgressNotifier._internal();

  // Underlying services
  final _progressService = VideoProgressService();
  final _assessmentUnlockService = AssessmentUnlockService();

  // Track passed assessments with full result data
  final Map<String, StoredAssessmentResult> _passedAssessments = {};

  // Track which modules have already shown the unlock snackbar
  final Set<String> _unlockMessageShown = {};

  // Track last viewed module
  String? _lastViewedModuleId;

  /// Gets the last viewed module ID
  String? get lastViewedModuleId => _lastViewedModuleId;

  /// Sets the last viewed module and notifies listeners
  void setLastViewedModule(String moduleId) {
    _lastViewedModuleId = moduleId;
    notifyListeners();
  }

  /// Returns true if the unlock snackbar has already been shown for this module
  bool hasShownUnlockMessage(String moduleId) {
    return _unlockMessageShown.contains(moduleId);
  }

  /// Marks the unlock snackbar as shown for this module (one-time flag)
  void markUnlockMessageShown(String moduleId) {
    _unlockMessageShown.add(moduleId);
  }

  /// Gets the current active module ID (first NOT fully completed module)
  String? getCurrentModuleId(List<String> orderedModuleIds) {
    for (final moduleId in orderedModuleIds) {
      if (!isModuleFullyCompleted(moduleId)) {
        return moduleId;
      }
    }
    // All modules completed, return last module
    return orderedModuleIds.isNotEmpty ? orderedModuleIds.last : null;
  }

  /// Gets progress for a specific module
  VideoProgress? getProgress(String moduleId) {
    return _progressService.getProgress(moduleId);
  }

  /// Checks if module content is 100% viewed/completed
  bool isProgress100(String moduleId) {
    return _progressService.isCompleted(moduleId);
  }

  /// Checks if a module is FULLY completed (100% progress AND assessment passed)
  bool isModuleFullyCompleted(String moduleId) {
    return isProgress100(moduleId) && isAssessmentPassed(moduleId);
  }

  /// Gets module status based on new rules
  ModuleStatus getModuleStatus(String moduleId) {
    final progress100 = isProgress100(moduleId);
    final assessmentPassed = isAssessmentPassed(moduleId);

    if (!progress100) {
      return ModuleStatus.pending;
    } else if (!assessmentPassed) {
      return ModuleStatus.assessmentPending;
    } else {
      return ModuleStatus.completed;
    }
  }

  /// Gets assessment status based on new rules
  AssessmentStatus getAssessmentStatus(String moduleId) {
    final progress100 = isProgress100(moduleId);
    final assessmentPassed = isAssessmentPassed(moduleId);

    if (!progress100) {
      return AssessmentStatus.locked;
    } else if (!assessmentPassed) {
      return AssessmentStatus.unlocked;
    } else {
      return AssessmentStatus.completed;
    }
  }

  /// Gets progress percentage for a module
  double getProgressPercentage(String moduleId) {
    return _progressService.getProgressPercentage(moduleId);
  }

  /// Checks if assessment is unlocked for a module (progress == 100%)
  bool isAssessmentUnlocked(String moduleId) {
    return isProgress100(moduleId);
  }

  /// Checks if assessment is passed for a module
  bool isAssessmentPassed(String moduleId) {
    return _passedAssessments.containsKey(moduleId);
  }

  /// Gets the score for a passed assessment
  int? getAssessmentScore(String moduleId) {
    return _passedAssessments[moduleId]?.percentage.round();
  }

  /// Gets the full assessment result
  StoredAssessmentResult? getAssessmentResult(String moduleId) {
    return _passedAssessments[moduleId];
  }

  /// Legacy method for backward compatibility
  bool isModuleCompleted(String moduleId) {
    return isProgress100(moduleId);
  }

  /// Updates module progress and notifies listeners.
  /// No-op if the module is already marked completed — prevents the
  /// periodic timer from ever downgrading a finished module.
  void updateProgress({
    required String moduleId,
    required double watchedSeconds,
    required double lastWatchedSecond,
    required double totalDuration,
    bool? isCompleted,
  }) {
    // Guard: never overwrite a completed module with lower progress
    if (_progressService.isCompleted(moduleId)) return;

    _progressService.updateProgress(
      moduleId: moduleId,
      watchedSeconds: watchedSeconds,
      lastWatchedSecond: lastWatchedSecond,
      totalDuration: totalDuration,
      isCompleted: isCompleted,
    );
    notifyListeners();
  }

  /// Marks module content as 100% complete and unlocks assessment
  void markModuleCompleted(String moduleId) {
    // Update progress to 100%
    _progressService.updateProgress(
      moduleId: moduleId,
      watchedSeconds: 100,
      lastWatchedSecond: 100,
      totalDuration: 100,
      isCompleted: true,
    );
    _progressService.markCompleted(moduleId);

    // Unlock assessment
    _assessmentUnlockService.unlockAssessmentForModule(moduleId);

    notifyListeners();
  }

  /// Marks an assessment as passed with full result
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

  /// Gets count of modules with 100% progress
  int getProgress100Count(List<String> moduleIds) {
    return moduleIds.where((id) => isProgress100(id)).length;
  }

  /// Gets count of fully completed modules (progress + assessment)
  int getFullyCompletedCount(List<String> moduleIds) {
    return moduleIds.where((id) => isModuleFullyCompleted(id)).length;
  }

  /// Gets count of passed assessments
  int getPassedAssessmentCount() {
    return _passedAssessments.length;
  }

  // ==========================================
  // NEW PROGRESS CALCULATION METHODS
  // ==========================================

  /// Gets training progress for a module (0-50%)
  ///
  /// Training contributes up to 50% of total module progress.
  /// Formula: trainingProgress = (contentProgress / 100) * 50
  ///
  /// Examples:
  /// - contentProgress = 0%   → trainingProgress = 0%
  /// - contentProgress = 20%  → trainingProgress = 10%
  /// - contentProgress = 100% → trainingProgress = 50%
  double getTrainingProgress(String moduleId) {
    final contentProgress = getProgressPercentage(moduleId); // 0-100%
    return (contentProgress / 100) * 50; // Convert to 0-50%
  }

  /// Gets assessment progress for a module (0 or 50%)
  ///
  /// Assessment contributes the remaining 50% of total progress.
  /// Binary: Either 0% (not completed) or 50% (completed)
  double getAssessmentProgress(String moduleId) {
    return isAssessmentPassed(moduleId) ? 50.0 : 0.0;
  }

  /// Gets total module progress (0-100%)
  ///
  /// Total progress = Training progress (0-50%) + Assessment progress (0 or 50%)
  ///
  /// Progress values:
  /// - 0%      → not started
  /// - 0-50%   → training in progress
  /// - 50%     → training done, assessment pending
  /// - 100%    → fully completed (training + assessment)
  double getTotalProgress(String moduleId) {
    final training = getTrainingProgress(moduleId);
    final assessment = getAssessmentProgress(moduleId);
    return training + assessment;
  }

  /// Checks if module is fully completed (100% total progress)
  /// Updated to use new progress calculation
  bool isModuleTotallyComplete(String moduleId) {
    return getTotalProgress(moduleId) >= 100.0;
  }

  // Stores assignedAt date per subject, set after subjects load
  final Map<String, DateTime> _subjectAssignedAt = {};

  // Stores module metadata needed for unlock calculation
  // key: moduleId, value: { mode, gapValue, gapUnit, day, subjectId }
  final Map<String, Map<String, dynamic>> _moduleMetadata = {};

  /// Called by SubjectService after loading subjects.
  /// Registers the metadata needed to calculate module lock status.
  void registerModules(List<Map<String, dynamic>> moduleMaps) {
    for (final m in moduleMaps) {
      final moduleId = m['id'] as String;
      _moduleMetadata[moduleId] = {
        'mode': m['mode'] ?? 'sequential',
        'gapValue': m['gapValue'] ?? 0,
        'gapUnit': m['gapUnit'] ?? 'days',
        'day': m['dayNumber'] ?? 1,
        'subjectId': m['subjectId'] ?? '',
        'assignedAt': m['assignedAt'],
      };
    }
    notifyListeners();
  }

  /// Returns true if the module is currently locked and inaccessible.
  ///
  /// Sequential mode:
  ///   Module N is locked if module N-1 is not fully completed.
  ///   Module 1 (day == 1) is always unlocked.
  ///
  /// Scheduled mode:
  ///   Module unlocks on: assignedAt + sum of gapValues of all modules up to and including this one.
  ///   Module 1 (day == 1) is always unlocked immediately.
  bool isModuleLocked(String moduleId) {
    final meta = _moduleMetadata[moduleId];
    if (meta == null) return false; // unknown module — don't lock

    final mode = meta['mode'] as String;
    final day = meta['day'] as int;
    final subjectId = meta['subjectId'] as String;

    // Day 1 is always unlocked regardless of mode
    if (day == 1) return false;

    if (mode == 'sequential') {
      // Find the module with day == this day - 1 in the same subject
      final prevModuleEntry = _moduleMetadata.entries.firstWhere(
        (e) => e.value['subjectId'] == subjectId && e.value['day'] == day - 1,
        orElse: () => MapEntry('', {}),
      );

      if (prevModuleEntry.key.isEmpty) return false;
      // Locked if previous module is not fully completed
      return !isModuleFullyCompleted(prevModuleEntry.key);
    }

    if (mode == 'scheduled') {
      final assignedAtStr = meta['assignedAt'] as String?;
      if (assignedAtStr == null) return false;

      final assignedAt = DateTime.tryParse(assignedAtStr);
      if (assignedAt == null) return false;

      // Sum gapValues of all modules in this subject with day <= this day
      int totalGapDays = 0;
      for (final entry in _moduleMetadata.entries) {
        final m = entry.value;
        if (m['subjectId'] != subjectId) continue;
        if ((m['day'] as int) > day) continue;

        final gapValue = m['gapValue'] as int? ?? 0;
        final gapUnit = m['gapUnit'] as String? ?? 'days';
        final gapDays = gapUnit == 'weeks' ? gapValue * 7 : gapValue;
        totalGapDays += gapDays;
      }

      final unlockDate = assignedAt.add(Duration(days: totalGapDays));
      return DateTime.now().isBefore(unlockDate);
    }

    return false;
  }

  /// Refreshes all listeners (useful for manual refresh)
  void refresh() {
    notifyListeners();
  }
}
