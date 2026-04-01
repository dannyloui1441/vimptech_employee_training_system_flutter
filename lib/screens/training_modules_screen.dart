import 'package:flutter/material.dart';
import '../models/training_module.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart'; // Includes ModuleStatus
import 'training_module_screen.dart';

/// Training Modules Screen
///
/// Main training screen showing all available training modules.
/// Displays modules in two sections:
/// - Pending Training Modules (not yet completed)
/// - Completed Training Modules (already viewed)
class TrainingModulesScreen extends StatefulWidget {
  final TrainingProgressNotifier progressNotifier;

  const TrainingModulesScreen({
    super.key,
    required this.progressNotifier,
  });

  @override
  State<TrainingModulesScreen> createState() => _TrainingModulesScreenState();
}

class _TrainingModulesScreenState extends State<TrainingModulesScreen> {
  /// Gets all available modules with fresh completion status
  List<TrainingModule> get _allModules {
    try {
      // Get modules from SubjectService cache
      final modulesData = SubjectService().getModulesAsMap();
      final List<TrainingModule> modules = [];

      for (final moduleData in modulesData) {
        final moduleId = moduleData['id'] as String;
        try {
          // Get fresh completion status from progressNotifier
          final isCompleted =
              widget.progressNotifier.isModuleCompleted(moduleId);
          modules.add(
            TrainingModule.fromJson({
              ...moduleData,
              'isCompleted': isCompleted,
            }),
          );
        } catch (e) {
          print('Failed to load module $moduleId: $e');
        }
      }

      return modules;
    } catch (e) {
      print('Failed to load modules: $e');
      return [];
    }
  }

  /// Handles module card tap
  /// Navigates to Training Module Screen
  void _handleModuleTap(TrainingModule module) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TrainingModuleScreen(
          moduleId: module.id,
          moduleTitle: module.title,
          contentType: module.contentType,
        ),
      ),
    );
    // No need to manually reload - parent ListenableBuilder will rebuild this screen
  }

  /// Gets pending modules (not yet completed)
  List<TrainingModule> get _pendingModules {
    return _allModules.where((module) => !module.isCompleted).toList();
  }

  /// Gets completed modules
  List<TrainingModule> get _completedModules {
    return _allModules.where((module) => module.isCompleted).toList();
  }

  /// Gets the icon for content type
  IconData _getContentTypeIcon(String contentType) {
    switch (contentType.toLowerCase()) {
      case 'video':
        return Icons.video_library;
      case 'audio':
        return Icons.headphones;
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'text':
      default:
        return Icons.article;
    }
  }

  /// Gets the color for content type badge
  Color _getContentTypeColor(String contentType) {
    switch (contentType.toLowerCase()) {
      case 'video':
        return Colors.red;
      case 'audio':
        return Colors.purple;
      case 'pdf':
        return Colors.orange;
      case 'text':
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Training'),
        automaticallyImplyLeading: false,
        elevation: 0,
      ),
      body: ListenableBuilder(
        listenable: TrainingProgressNotifier(),
        builder: (context, _) => _buildTrainingContent(),
      ),
    );
  }

  /// Builds the main training content with Pending and Completed sections
  Widget _buildTrainingContent() {
    final pendingModules = _pendingModules;
    final completedModules = _completedModules;

    return RefreshIndicator(
      onRefresh: () async {
        // Just trigger a rebuild by calling setState
        setState(() {});
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pending Training Modules Section
            _buildSectionHeader(
              title: 'Pending Training Modules',
              count: pendingModules.length,
              icon: Icons.pending_actions,
            ),
            const SizedBox(height: 12),
            if (pendingModules.isEmpty)
              _buildEmptyState('No pending modules. Great job! 🎉')
            else
              ...pendingModules.map((module) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildModuleCard(module, isCompleted: false),
                  )),

            const SizedBox(height: 32),

            // Completed Training Modules Section
            _buildSectionHeader(
              title: 'Completed Training Modules',
              count: completedModules.length,
              icon: Icons.check_circle,
            ),
            const SizedBox(height: 12),
            if (completedModules.isEmpty)
              _buildEmptyState('No completed modules yet. Start your training!')
            else
              ...completedModules.map((module) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildModuleCard(module, isCompleted: true),
                  )),
          ],
        ),
      ),
    );
  }

  /// Builds section header with title, count, and icon
  Widget _buildSectionHeader({
    required String title,
    required int count,
    required IconData icon,
  }) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).primaryColor, size: 24),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            count.toString(),
            style: TextStyle(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  /// Builds empty state message
  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
                fontStyle: FontStyle.italic,
              ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  /// Builds a module card with title, description, badges, and action button
  Widget _buildModuleCard(TrainingModule module, {required bool isCompleted}) {
    // Get module status from notifier
    final moduleStatus = widget.progressNotifier.getModuleStatus(module.id);

    // Determine status text and colors
    String statusText;
    Color statusColor;
    Color statusBgColor;

    switch (moduleStatus) {
      case ModuleStatus.completed:
        statusText = 'Completed';
        statusColor = const Color(0xFF4CAF50);
        statusBgColor = const Color(0xFF4CAF50).withOpacity(0.1);
        break;
      case ModuleStatus.assessmentPending:
        statusText = 'Assessment Pending';
        statusColor = const Color(0xFF26A69A);
        statusBgColor = const Color(0xFF26A69A).withOpacity(0.1);
        break;
      case ModuleStatus.pending:
        // Check if training is in progress
        final trainingProg =
            widget.progressNotifier.getProgressPercentage(module.id);
        if (trainingProg > 0) {
          statusText = 'In Progress';
          statusColor = const Color(0xFF3F51B5);
          statusBgColor = const Color(0xFF3F51B5).withOpacity(0.1);
        } else {
          statusText = 'Not Started';
          statusColor = Colors.grey;
          statusBgColor = Colors.grey.withOpacity(0.1);
        }
        break;
    }

    // Get raw content progress (0–100%) for the training-only bar
    final contentProgress =
        widget.progressNotifier.getProgressPercentage(module.id); // 0–100%

    // Fully completed modules get a subtle green left border
    final isFullyCompleted = moduleStatus == ModuleStatus.completed;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isFullyCompleted
            ? const BorderSide(color: Color(0xFF4CAF50), width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () {
          final isLocked = TrainingProgressNotifier().isModuleLocked(module.id);
          if (isLocked) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                    'This module is not available yet. Complete the previous module first.'),
                backgroundColor: Colors.orange,
              ),
            );
            return;
          }
          _handleModuleTap(module);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Day badge
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Day ${module.dayNumber}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF3F51B5),
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusBgColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: statusColor,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (moduleStatus == ModuleStatus.completed) ...[
                          Icon(
                            Icons.check_circle,
                            size: 13,
                            color: statusColor,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          statusText,
                          style: TextStyle(
                            color: statusColor.withOpacity(0.8),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Show lock overlay if module is locked
              if (TrainingProgressNotifier().isModuleLocked(module.id))
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_outline,
                          size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 6),
                      Text(
                        'Locked — complete previous module to unlock',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),

              // Title Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      module.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Description
              Text(
                module.description,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),

              // Content Type Badge and Action Button Row
              Row(
                children: [
                  // Content Type Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _getContentTypeColor(module.contentType)
                          .withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getContentTypeIcon(module.contentType),
                          size: 16,
                          color: _getContentTypeColor(module.contentType),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          module.contentType.toUpperCase(),
                          style: TextStyle(
                            color: _getContentTypeColor(module.contentType),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),

                  // Action Button
                  if (moduleStatus == ModuleStatus.completed)
                    // Completed: show a muted outlined review button
                    OutlinedButton.icon(
                      onPressed: () => _handleModuleTap(module),
                      icon: const Icon(
                        Icons.replay,
                        size: 16,
                        color: Color(0xFF4CAF50),
                      ),
                      label: const Text(
                        'Review',
                        style: TextStyle(
                          color: Color(0xFF4CAF50),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        side: const BorderSide(
                          color: Color(0xFF4CAF50),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    )
                  else
                    ElevatedButton(
                      onPressed: () => _handleModuleTap(module),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        moduleStatus == ModuleStatus.assessmentPending
                            ? 'Take Assessment'
                            : contentProgress > 0
                                ? 'Continue'
                                : 'Start Training',
                      ),
                    ),
                ],
              ),

              // Training-only Progress Bar + Status Label
              const SizedBox(height: 16),
              Builder(builder: (context) {
                // Determine bar color and status label
                final Color barColor;
                final String progressLabel;
                final Color labelColor;

                if (moduleStatus == ModuleStatus.completed) {
                  barColor = const Color(0xFF4CAF50);
                  progressLabel = '✓  Completed';
                  labelColor = const Color(0xFF4CAF50);
                } else if (moduleStatus == ModuleStatus.assessmentPending) {
                  barColor = const Color(0xFF26A69A);
                  progressLabel = 'Training Completed · Assessment Pending';
                  labelColor = const Color(0xFF26A69A);
                } else {
                  barColor = const Color(0xFF3F51B5);
                  progressLabel = contentProgress > 0
                      ? 'In Progress · ${contentProgress.round()}%'
                      : 'Not Started';
                  labelColor = contentProgress > 0
                      ? const Color(0xFF3F51B5)
                      : Colors.grey;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: contentProgress / 100.0,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      progressLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: labelColor,
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
