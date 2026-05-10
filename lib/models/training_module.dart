/// Training Module Model
///
/// Represents a training module with content and assessment information
class TrainingModule {
  final String id;
  final String title;
  final String description;
  final String contentType; // text, pdf, video, audio
  final String content; // Actual content or URL/path
  final String assessmentStatus; // not_started, in_progress, completed
  final int? totalPages; // For text content pagination
  final int? currentPage; // Current page/section
  final int module; // Module sequence number
  final int scheduledDay; // Computed scheduled day from API
  final String type; // Simplified module type (video/pdf)
  final bool isCompleted;
  final String mode; // 'sequential' or 'scheduled'
  final int gapValue; // gap between modules
  final String gapUnit; // 'days', 'hours', etc.
  final String? materialType; // content type from API ("video", "pdf", "audio")
  final String? mediaUrl; // actual URL or asset path from API
  final bool isLocked; // controls whether module is accessible
  final int? unlockInDays;
  final String? unlockDate;
  final String? subjectId;
  final int contentProgressPercent;
  final bool assessmentPassed;
  final int overallProgress;

  TrainingModule({
    required this.id,
    required this.title,
    required this.description,
    required this.contentType,
    required this.content,
    this.assessmentStatus = 'not_started',
    this.totalPages,
    this.currentPage,
    this.module = 1,
    this.scheduledDay = 1,
    String? type,
    this.isCompleted = false,
    this.mode = 'sequential',
    this.gapValue = 0,
    this.gapUnit = 'days',
    this.materialType,
    this.mediaUrl,
    this.isLocked = false,
    this.unlockInDays,
    this.unlockDate,
    this.subjectId,
    this.contentProgressPercent = 0,
    this.assessmentPassed = false,
    this.overallProgress = 0,
  }) : type = type ?? contentType;

  /// Creates a TrainingModule from JSON
  factory TrainingModule.fromJson(Map<String, dynamic> json) {
    return TrainingModule(
      id: json['id'] ?? json['moduleId']?.toString() ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      contentType: json['contentType'] ?? 'text',
      content: json['content'] ?? '',
      assessmentStatus: json['assessmentStatus'] ?? 'not_started',
      totalPages: json['totalPages'],
      currentPage: json['currentPage'],
      module: json['module'] ?? json['day'] ?? 1,
      scheduledDay: json['scheduledDay'] ?? 1,
      type: json['type'] ?? json['contentType'] ?? 'text',
      isCompleted: json['isCompleted'] ?? false,
      mode: json['mode'] ?? 'sequential',
      gapValue: json['gapValue'] ?? 0,
      gapUnit: json['gapUnit'] ?? 'days',
      materialType: json['materialType'],
      mediaUrl: json['mediaUrl'],
      isLocked: json['is_locked'] ?? json['isLocked'] ?? false,
      unlockInDays: json['unlock_in_days'] ?? json['unlockInDays'],
      unlockDate: json['unlock_date'] ?? json['unlockDate'],
      subjectId: json['subjectId'],
      contentProgressPercent: json['content_progress_percent'] ??
          json['contentProgressPercent'] ??
          0,
      assessmentPassed:
          json['assessment_passed'] ?? json['assessmentPassed'] ?? false,
      overallProgress: json['overall_progress'] ?? json['overallProgress'] ?? 0,
    );
  }

  /// Converts TrainingModule to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'contentType': contentType,
      'content': content,
      'assessmentStatus': assessmentStatus,
      'totalPages': totalPages,
      'currentPage': currentPage,
      'module': module,
      'scheduledDay': scheduledDay,
      'type': type,
      'isCompleted': isCompleted,
      'mode': mode,
      'gapValue': gapValue,
      'gapUnit': gapUnit,
      'materialType': materialType,
      'mediaUrl': mediaUrl,
      'isLocked': isLocked,
      'unlockInDays': unlockInDays,
      'unlockDate': unlockDate,
      'subjectId': subjectId,
      'contentProgressPercent': contentProgressPercent,
      'assessmentPassed': assessmentPassed,
      'overallProgress': overallProgress,
    };
  }
}
