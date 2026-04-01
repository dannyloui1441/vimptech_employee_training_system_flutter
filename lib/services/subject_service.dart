import '../models/training_module.dart';
import 'api_service.dart';
import 'training_progress_notifier.dart';

/// Subject Service
/// Fetches the employee's assigned subjects and modules from the backend.
/// Caches the result in memory so screens don't make repeated API calls.
class SubjectService {
  // Singleton
  static final SubjectService _instance = SubjectService._internal();
  factory SubjectService() => _instance;
  SubjectService._internal();

  final _api = ApiService();

  // In-memory cache
  List<Map<String, dynamic>> _subjects = [];
  List<TrainingModule> _modules = [];
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<Map<String, dynamic>> get subjects => _subjects;
  List<TrainingModule> get modules => _modules;

  /// Fetches subjects from API and builds the module list.
  /// Call this once after login.
  Future<void> loadSubjects() async {
    print('LOAD SUBJECTS CALLED');
    print('API isAuthenticated: ${ApiService().isAuthenticated}');
    print('API employeeId: ${ApiService().employeeId}');
    final subjectData = await _api.fetchMySubjects();
    _subjects = subjectData;

    final List<TrainingModule> allModules = [];

    for (final subject in subjectData) {
      final subjectId = subject['id'] as String;
      final mode = subject['mode'] as String? ?? 'sequential';
      final assignedAt = subject['assignedAt'] as String?;

      // Store first subject ID in ApiService for assessment submission
      if (_api.subjectId == null) {
        _api.setSubjectId(subjectId);
      }

      final rawModules =
          List<Map<String, dynamic>>.from(subject['modules'] ?? []);

      for (final rawModule in rawModules) {
        final materials =
            List<Map<String, dynamic>>.from(rawModule['materials'] ?? []);
        final firstMaterial = materials.isNotEmpty ? materials.first : null;

        allModules.add(TrainingModule.fromJson({
          'id': rawModule['id'],
          'title': firstMaterial?['title'] ?? 'Module ${rawModule['day']}',
          'description': '',
          'contentType': firstMaterial?['type'] ?? 'video',
          'content': firstMaterial?['mediaUrl'] ?? '',
          'dayNumber': rawModule['day'],
          'type': firstMaterial?['type'] ?? 'video',
          'mode': mode,
          'gapValue': rawModule['gapValue'] ?? 0,
          'gapUnit': rawModule['gapUnit'] ?? 'days',
          'materialType': firstMaterial?['type'],
          'mediaUrl': firstMaterial?['mediaUrl'],
          'assignedAt': assignedAt,
          'subjectId': subjectId,
          'isLocked': false, // unlock logic handled by TrainingProgressNotifier
        }));
      }
    }

    _modules = allModules;
    _loaded = true;

    // Register module metadata with TrainingProgressNotifier for unlock logic
    TrainingProgressNotifier().registerModules(getModulesAsMap());
  }

  /// Returns modules as List<Map<String, dynamic>> for screens
  /// that expect the old DummyDatabase format
  List<Map<String, dynamic>> getModulesAsMap() {
    return _modules
        .map((m) => {
              'id': m.id,
              'title': m.title,
              'description': m.description,
              'contentType': m.contentType,
              'content': m.content,
              'dayNumber': m.dayNumber,
              'type': m.type,
              'mode': m.mode,
              'gapValue': m.gapValue,
              'gapUnit': m.gapUnit,
              'materialType': m.materialType,
              'mediaUrl': m.mediaUrl,
              'isLocked': m.isLocked,
              'youtubeUrl': m.mediaUrl,
              'pdfAssetPath': m.mediaUrl,
              'assignedAt': m.toJson()['assignedAt'],
              'subjectId': m.toJson()['subjectId'],
            })
        .toList();
  }

  /// Clears cache on logout
  void clear() {
    _subjects = [];
    _modules = [];
    _loaded = false;
  }
}
