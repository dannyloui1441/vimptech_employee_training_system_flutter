// DEPRECATED — VideoProgressService has been removed.
// All progress tracking is now backend-driven via SubjectService.
//
// This file is kept as a stub to prevent import errors during migration.
// It can be safely deleted once all references are confirmed removed.

class VideoProgressService {
  static final VideoProgressService _instance = VideoProgressService._internal();
  factory VideoProgressService() => _instance;
  VideoProgressService._internal();
}
