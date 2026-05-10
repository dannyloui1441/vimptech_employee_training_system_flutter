/// Video Progress Model
///
/// Stores progress information for video-based training modules
class VideoProgress {
  final String moduleId;
  final double
      watchedSeconds; // Maximum position reached (can't seek beyond this)
  final double lastWatchedSecond; // Last position for resume
  final double totalDuration; // Total video duration in seconds
  final double progressPercentage; // Calculated progress percentage
  final bool isCompleted; // True when video ends

  VideoProgress({
    required this.moduleId,
    required this.watchedSeconds,
    required this.lastWatchedSecond,
    required this.totalDuration,
    required this.progressPercentage,
    required this.isCompleted,
  });

  /// Creates VideoProgress from JSON
  factory VideoProgress.fromJson(Map<String, dynamic> json) {
    return VideoProgress(
      moduleId: json['moduleId'] ?? '',
      watchedSeconds: (json['watchedSeconds'] ?? 0).toDouble(),
      lastWatchedSecond: (json['lastWatchedSecond'] ?? 0).toDouble(),
      totalDuration: (json['totalDuration'] ?? 0).toDouble(),
      progressPercentage: (json['progressPercentage'] ?? 0).toDouble(),
      isCompleted: json['isCompleted'] ?? false,
    );
  }

  /// Converts VideoProgress to JSON
  Map<String, dynamic> toJson() {
    return {
      'moduleId': moduleId,
      'watchedSeconds': watchedSeconds,
      'lastWatchedSecond': lastWatchedSecond,
      'totalDuration': totalDuration,
      'progressPercentage': progressPercentage,
      'isCompleted': isCompleted,
    };
  }

  /// Creates a copy with updated fields
  VideoProgress copyWith({
    String? moduleId,
    double? watchedSeconds,
    double? lastWatchedSecond,
    double? totalDuration,
    double? progressPercentage,
    bool? isCompleted,
  }) {
    return VideoProgress(
      moduleId: moduleId ?? this.moduleId,
      watchedSeconds: watchedSeconds ?? this.watchedSeconds,
      lastWatchedSecond: lastWatchedSecond ?? this.lastWatchedSecond,
      totalDuration: totalDuration ?? this.totalDuration,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  /// Calculates and returns updated progress
  static VideoProgress calculate({
    required String moduleId,
    required double watchedSeconds,
    required double lastWatchedSecond,
    required double totalDuration,
    required bool isCompleted,
  }) {
    final percentage = totalDuration > 0
        ? (watchedSeconds / totalDuration * 100).clamp(0.0, 100.0)
        : 0.0;

    return VideoProgress(
      moduleId: moduleId,
      watchedSeconds: watchedSeconds,
      lastWatchedSecond: lastWatchedSecond,
      totalDuration: totalDuration,
      progressPercentage: percentage,
      isCompleted: isCompleted,
    );
  }
}
