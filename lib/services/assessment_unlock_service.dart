/// Assessment Unlock Service
///
/// Manages assessment unlock status based on module completion.
/// Assessment unlocks when any video completes OR PDF opens.
class AssessmentUnlockService {
  // Singleton instance
  static final AssessmentUnlockService _instance =
      AssessmentUnlockService._internal();
  factory AssessmentUnlockService() => _instance;
  AssessmentUnlockService._internal();

  // Assessment unlock status per module
  final Map<String, bool> _unlockedByModule = {};

  /// Checks if assessment is unlocked
  bool isAssessmentUnlocked(String moduleId) =>
      _unlockedByModule[moduleId] ?? false;

  /// Unlocks the assessment
  void unlockAssessmentForModule(String moduleId) {
    _unlockedByModule[moduleId] = true;
  }

  /// Locks the assessment for a module (for testing/reset)
  void lockAssessmentForModule(String moduleId) {
    _unlockedByModule[moduleId] = false;
  }

  /// Resets unlock status
  void reset() {
    _unlockedByModule.clear();
  }
}
