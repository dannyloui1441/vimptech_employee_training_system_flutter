import 'package:flutter/material.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import '../widgets/segmented_progress_bar.dart';

/// Progress Screen
///
/// Displays detailed training progress and statistics.
class ProgressScreen extends StatefulWidget {
  final String? employeeId;
  final TrainingProgressNotifier progressNotifier;

  const ProgressScreen({
    Key? key,
    this.employeeId,
    required this.progressNotifier,
  }) : super(key: key);

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  /// Loads modules and calculates progress statistics
  Map<String, dynamic> _calculateProgress() {
    // Get all modules
    final modules = SubjectService().getModulesAsMap();
    final totalModules = modules.length;

    // Calculate completed and total progress using NEW methods
    int fullyCompletedModules = 0;
    double cumulativeTotalProgress = 0;

    for (var module in modules) {
      final moduleId = module['id'] as String;
      final totalProgress =
          widget.progressNotifier.getTotalProgress(moduleId); // 0-100%

      cumulativeTotalProgress += totalProgress;

      if (totalProgress >= 100.0) {
        fullyCompletedModules++;
      }
    }

    final pendingModules = totalModules - fullyCompletedModules;
    final overallPercentage =
        totalModules > 0 ? cumulativeTotalProgress / totalModules : 0;

    return {
      'modules': modules,
      'totalModules': totalModules,
      'completedModules': fullyCompletedModules,
      'pendingModules': pendingModules,
      'overallPercentage': overallPercentage,
    };
  }

  /// Gets the icon for content type
  IconData _getContentTypeIcon(String contentType) {
    switch (contentType.toLowerCase()) {
      case 'video':
        return Icons.play_circle_outline;
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'audio':
        return Icons.headphones;
      case 'text':
      default:
        return Icons.article;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Progress'),
      ),
      body: ListenableBuilder(
        listenable: TrainingProgressNotifier(),
        builder: (context, _) {
          // Calculate fresh stats on every notifier change
          final stats = _calculateProgress();
          final modules = stats['modules'] as List<Map<String, dynamic>>;
          final totalModules = stats['totalModules'] as int;
          final completedModules = stats['completedModules'] as int;
          final pendingModules = stats['pendingModules'] as int;
          final overallPercentage = stats['overallPercentage'] as double;

          return RefreshIndicator(
            onRefresh: () async {
              TrainingProgressNotifier().refresh();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Overall Progress Card
                  _buildOverallProgressCard(
                    totalModules,
                    completedModules,
                    pendingModules,
                    overallPercentage,
                  ),
                  const SizedBox(height: 24),

                  // Modules Header
                  const Text(
                    'Training Modules',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Module List
                  ...modules.map((module) => _buildModuleCard(module)).toList(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Builds overall progress statistics card
  Widget _buildOverallProgressCard(
    int totalModules,
    int completedModules,
    int pendingModules,
    double overallPercentage,
  ) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Title
            const Text(
              'Overall Training Progress',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),

            // Circular Progress
            SizedBox(
              width: 140,
              height: 140,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: CircularProgressIndicator(
                      value: overallPercentage / 100,
                      strokeWidth: 12,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        overallPercentage >= 100 ? Colors.green : Colors.blue,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${overallPercentage.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: overallPercentage >= 100
                              ? const Color(0xFF4CAF50)
                              : null,
                        ),
                      ),
                      Text(
                        overallPercentage >= 100
                            ? 'Fully\nCompleted'
                            : 'Complete',
                        style: TextStyle(
                          fontSize: overallPercentage >= 100 ? 11 : 14,
                          color: overallPercentage >= 100
                              ? const Color(0xFF4CAF50)
                              : Colors.grey,
                          fontWeight: overallPercentage >= 100
                              ? FontWeight.w700
                              : FontWeight.normal,
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Statistics Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Total',
                  totalModules.toString(),
                  Colors.blue,
                ),
                _buildStatItem(
                  'Completed',
                  completedModules.toString(),
                  Colors.green,
                ),
                _buildStatItem(
                  'Pending',
                  pendingModules.toString(),
                  Colors.orange,
                ),
              ],
            ),

            // Fully Completed Banner
            if (overallPercentage >= 100) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF4CAF50).withOpacity(0.4),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified,
                      color: Color(0xFF4CAF50),
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Fully Completed — All modules done!',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4CAF50),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Builds a statistic item
  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  /// Builds a module card with progress
  Widget _buildModuleCard(Map<String, dynamic> module) {
    final moduleId = module['id'] as String;
    final title = module['title'] as String;
    final contentType = module['contentType'] as String;
    final dayNumber = module['dayNumber'] ?? 1;

    // Get progress values
    final trainingProgress =
        widget.progressNotifier.getTrainingProgress(moduleId); // 0-50%
    final assessmentProgress =
        widget.progressNotifier.getAssessmentProgress(moduleId); // 0 or 50%
    final totalProgress =
        widget.progressNotifier.getTotalProgress(moduleId); // 0-100%
    final assessmentStatus =
        widget.progressNotifier.getAssessmentStatus(moduleId);

    // Determine status
    final isFullyComplete = totalProgress >= 100.0;
    String statusText;
    Color statusColor;

    if (isFullyComplete) {
      statusText = 'Completed';
      statusColor = const Color(0xFF4CAF50);
    } else if (trainingProgress >= 50.0) {
      statusText = 'Assessment Pending';
      statusColor = const Color(0xFF26A69A);
    } else if (trainingProgress > 0) {
      statusText = 'In Progress';
      statusColor = const Color(0xFF3F51B5);
    } else {
      statusText = 'Not Started';
      statusColor = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Row
            Row(
              children: [
                Icon(
                  _getContentTypeIcon(contentType),
                  color: isFullyComplete
                      ? const Color(0xFF4CAF50)
                      : const Color(0xFF3F51B5),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Day $dayNumber • ${contentType.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // SINGLE Segmented Progress Bar
            SegmentedProgressBar(
              trainingProgress: trainingProgress,
              assessmentProgress: assessmentProgress,
              height: 14.0,
              primaryColor: isFullyComplete
                  ? const Color(0xFF4CAF50)
                  : const Color(0xFF3F51B5),
              showLabels: true,
              showDivider: true,
            ),

            // Assessment status hint
            if (assessmentStatus == AssessmentStatus.locked) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.lock_outline, size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    'Complete training to unlock assessment',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[500],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
