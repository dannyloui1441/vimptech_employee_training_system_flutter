import 'package:flutter/material.dart';
import '../models/training_module.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import '../utils/app_design.dart';

/// Progress Screen
///
/// Displays detailed training progress and statistics.
/// ALL progress data comes from backend via SubjectService.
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
  /// Loads modules and calculates progress statistics — BACKEND ONLY
  Map<String, dynamic> _calculateProgress() {
    final modules = SubjectService().modules;
    final totalModules = modules.length;

    // Use backend overallProgress directly
    int completedModules = 0;
    double totalProgressSum = 0;

    for (var module in modules) {
      final overallProgress = module.overallProgress;
      totalProgressSum += overallProgress;
      if (overallProgress >= 100) {
        completedModules++;
      }
    }

    final pendingModules = totalModules - completedModules;
    final overallPercentage = totalModules > 0
        ? totalProgressSum / (totalModules * 100) * 100
        : 0.0;

    return {
      'modules': modules,
      'totalModules': totalModules,
      'completedModules': completedModules,
      'pendingModules': pendingModules,
      'overallPercentage': overallPercentage,
    };
  }

  /// Gets the icon for content type
  IconData _getContentTypeIcon(String contentType) {
    switch (contentType.toLowerCase()) {
      case 'video':
        return Icons.play_circle_outline_rounded;
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'audio':
        return Icons.headphones_rounded;
      case 'text':
      default:
        return Icons.article_rounded;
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
          final modules = stats['modules'] as List<TrainingModule>;
          final totalModules = stats['totalModules'] as int;
          final completedModules = stats['completedModules'] as int;
          final pendingModules = stats['pendingModules'] as int;
          final overallPercentage = stats['overallPercentage'] as double;

          return RefreshIndicator(
            onRefresh: () async {
              await SubjectService().loadSubjects();
              TrainingProgressNotifier().refresh();
            },
            color: AppDesign.primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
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
                  const SizedBox(height: 28),

                  // Modules Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: AppDesign.iconContainer(AppDesign.accent),
                        child: const Icon(
                          Icons.school_rounded,
                          color: AppDesign.accent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Training Modules',
                        style: AppDesign.sectionTitle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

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
    final isComplete = overallPercentage >= 100;
    final progressColor = AppDesign.accent;

    return Container(
      decoration: AppDesign.cardDecorationElevated,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Title
            Text(
              'Overall Training Progress',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppDesign.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 24),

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
                      strokeWidth: 10,
                      backgroundColor: AppDesign.surfaceAlt,
                      valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${overallPercentage.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: isComplete
                              ? AppDesign.success
                              : AppDesign.textPrimary,
                          letterSpacing: -1,
                        ),
                      ),
                      Text(
                        isComplete
                            ? 'Fully\nCompleted'
                            : 'Complete',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppDesign.textPrimary,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Statistics Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Total',
                  totalModules.toString(),
                  AppDesign.primaryLight,
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: AppDesign.divider,
                ),
                _buildStatItem(
                  'Completed',
                  completedModules.toString(),
                  AppDesign.success,
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: AppDesign.divider,
                ),
                _buildStatItem(
                  'Pending',
                  pendingModules.toString(),
                  AppDesign.warning,
                ),
              ],
            ),

            // Fully Completed Banner
            if (isComplete) ...[
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: AppDesign.tintedContainer(AppDesign.success),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      color: AppDesign.success,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Fully Completed — All modules done!',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppDesign.success,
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
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppDesign.textTertiary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  /// Builds a module card with progress — BACKEND ONLY
  Widget _buildModuleCard(TrainingModule module) {
    final title = module.title;
    final contentType = module.contentType;
    final moduleNum = module.module;
    final scheduledDay = module.scheduledDay;

    // Get backend progress values directly
    final overallProgress = module.overallProgress;
    final contentProgress = module.contentProgressPercent;
    final assessmentPassed = module.assessmentPassed;

    // Determine status from backend data
    final isFullyComplete = overallProgress >= 100;
    String statusText;
    Color statusColor;

    if (isFullyComplete) {
      statusText = 'Completed';
      statusColor = AppDesign.success;
    } else if (contentProgress >= 100 && !assessmentPassed) {
      statusText = 'Assessment Pending';
      statusColor = AppDesign.accent;
    } else if (overallProgress > 0) {
      statusText = 'In Progress';
      statusColor = AppDesign.primaryLight;
    } else {
      statusText = 'Not Started';
      statusColor = AppDesign.textTertiary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppDesign.cardBg,
        borderRadius: BorderRadius.circular(AppDesign.radiusLg),
        border: Border.all(
          color: isFullyComplete
              ? AppDesign.success.withOpacity(0.25)
              : AppDesign.border.withOpacity(0.5),
          width: 0.5,
        ),
        boxShadow: AppDesign.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: AppDesign.iconContainer(AppDesign.accent),
                  child: Icon(
                    _getContentTypeIcon(contentType),
                    color: AppDesign.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppDesign.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Module $moduleNum • Day $scheduledDay • ${contentType.toUpperCase()}',
                        style: AppDesign.caption,
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: AppDesign.statusBadge(statusColor),
                  child: Text(
                    statusText,
                    style: AppDesign.badgeLabel.copyWith(
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Progress bar using overallProgress from backend
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesign.radiusXs),
              child: LinearProgressIndicator(
                value: overallProgress / 100.0,
                backgroundColor: AppDesign.surfaceAlt,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppDesign.accent,
                ),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 10),

            // Progress label
            Text(
              isFullyComplete
                  ? '✓  Completed'
                  : overallProgress > 0
                      ? 'Overall Progress: $overallProgress%'
                      : 'Not Started',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppDesign.textPrimary,
              ),
            ),

            // Assessment status hint
            if (contentProgress < 100) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 14, color: AppDesign.textMuted),
                  const SizedBox(width: 6),
                  Text(
                    'Complete training to unlock assessment',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppDesign.textMuted,
                      fontWeight: FontWeight.w500,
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
