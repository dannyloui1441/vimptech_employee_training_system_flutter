import '../models/video_progress.dart';

/// Video Progress Service
///
/// Manages video progress tracking locally (in-memory for now)
/// Future enhancement: Persist to local storage or backend API
class VideoProgressService {
  // Singleton instance
  static final VideoProgressService _instance =
      VideoProgressService._internal();
  factory VideoProgressService() => _instance;
  VideoProgressService._internal();

  // In-memory storage for video progress
  final Map<String, VideoProgress> _progressMap = {};

  /// Updates progress for a specific module.
  /// No-op if the module is already completed — prevents any caller from
  /// downgrading a finished module back to a lower progress value.
  void updateProgress({
    required String moduleId,
    required double watchedSeconds,
    required double lastWatchedSecond,
    required double totalDuration,
    bool? isCompleted,
  }) {
    // Guard: never overwrite a completed entry
    final existing = _progressMap[moduleId];
    if (existing != null && existing.isCompleted) return;

    final progress = VideoProgress.calculate(
      moduleId: moduleId,
      watchedSeconds: watchedSeconds,
      lastWatchedSecond: lastWatchedSecond,
      totalDuration: totalDuration,
      isCompleted: isCompleted ?? false,
    );
    _progressMap[moduleId] = progress;
  }

  /// Marks a module as completed (called when video ends)
  void markCompleted(String moduleId) {
    final existing = _progressMap[moduleId];
    if (existing != null) {
      _progressMap[moduleId] = existing.copyWith(isCompleted: true);
    }
  }

  /// Gets progress for a specific module
  VideoProgress? getProgress(String moduleId) {
    return _progressMap[moduleId];
  }

  /// Checks if a module has any progress
  bool hasProgress(String moduleId) {
    return _progressMap.containsKey(moduleId);
  }

  /// Gets progress percentage for a module (0-100)
  double getProgressPercentage(String moduleId) {
    final progress = _progressMap[moduleId];
    return progress?.progressPercentage ?? 0.0;
  }

  /// Checks if a module is completed (>= 95%)
  bool isCompleted(String moduleId) {
    final progress = _progressMap[moduleId];
    return progress?.isCompleted ?? false;
  }

  /// Clears progress for a specific module
  void clearProgress(String moduleId) {
    _progressMap.remove(moduleId);
  }

  /// Clears all progress data
  void clearAll() {
    _progressMap.clear();
  }

  /// Gets all progress data (for debugging or export)
  Map<String, VideoProgress> getAllProgress() {
    return Map.from(_progressMap);
  }
}
