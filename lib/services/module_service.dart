import '../models/training_module.dart';
import 'subject_service.dart';

/// Module Service
/// Now reads from SubjectService cache instead of DummyDatabase.
class ModuleService {
  final _subjectService = SubjectService();

  Future<TrainingModule> fetchModule(String moduleId) async {
    // Find module in cached subjects
    final module =
        _subjectService.modules.where((m) => m.id == moduleId).firstOrNull;

    if (module != null) return module;
    throw Exception('Module not found: $moduleId');
  }
}
