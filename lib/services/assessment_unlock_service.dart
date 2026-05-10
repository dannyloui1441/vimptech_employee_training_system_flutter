// DEPRECATED — AssessmentUnlockService has been removed.
// Assessment unlock status is now determined by backend-provided
// contentProgressPercent >= 100 on the TrainingModule model.
//
// This file is kept as a stub to prevent import errors during migration.
// It can be safely deleted once all references are confirmed removed.

class AssessmentUnlockService {
  static final AssessmentUnlockService _instance =
      AssessmentUnlockService._internal();
  factory AssessmentUnlockService() => _instance;
  AssessmentUnlockService._internal();

  bool isAssessmentUnlocked(String moduleId) => false;
  void unlockAssessmentForModule(String moduleId) {}
  void lockAssessmentForModule(String moduleId) {}
  void reset() {}
}
