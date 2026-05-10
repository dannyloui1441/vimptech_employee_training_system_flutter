import 'package:flutter/material.dart';
import '../models/training_module.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import '../utils/app_design.dart';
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
    return SubjectService().modules;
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
    return _allModules.where((module) => module.overallProgress < 100).toList();
  }

  /// Gets completed modules
  List<TrainingModule> get _completedModules {
    return _allModules.where((module) => module.overallProgress >= 100).toList();
  }

  /// Gets the icon for content type
  IconData _getContentTypeIcon(String contentType) {
    switch (contentType.toLowerCase()) {
      case 'video':
        return Icons.play_circle_outline_rounded;
      case 'audio':
        return Icons.headphones_rounded;
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'text':
      default:
        return Icons.article_rounded;
    }
  }

  /// Gets the color for content type badge
  Color _getContentTypeColor(String contentType) {
    switch (contentType.toLowerCase()) {
      case 'video':
        return const Color(0xFFCC4444);
      case 'audio':
        return const Color(0xFF7B4FB0);
      case 'pdf':
        return const Color(0xFFD4870E);
      case 'text':
      default:
        return AppDesign.primaryLight;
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
        await SubjectService().loadSubjects();
        widget.progressNotifier.refresh();
        if (mounted) setState(() {});
      },
      color: AppDesign.accent,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pending Training Modules Section
            _buildSectionHeader(
              title: 'Pending Training Modules',
              count: pendingModules.length,
              icon: Icons.pending_actions_rounded,
              color: AppDesign.accent,
            ),
            const SizedBox(height: 14),
            if (pendingModules.isEmpty)
              _buildEmptyState('No pending modules. Great job! 🎉')
            else
              ...pendingModules.map((module) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _buildModuleCard(module, isCompleted: false),
                  )),

            const SizedBox(height: 28),

            // Completed Training Modules Section
            _buildSectionHeader(
              title: 'Completed Training Modules',
              count: completedModules.length,
              icon: Icons.check_circle_rounded,
              color: AppDesign.success,
            ),
            const SizedBox(height: 14),
            if (completedModules.isEmpty)
              _buildEmptyState('No completed modules yet. Start your training!')
            else
              ...completedModules.map((module) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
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
    Color? color,
  }) {
    final headerColor = color ?? AppDesign.primary;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: AppDesign.iconContainer(headerColor),
          child: Icon(icon, color: headerColor, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: AppDesign.sectionTitle,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: AppDesign.statusBadge(headerColor),
          child: Text(
            count.toString(),
            style: TextStyle(
              color: headerColor,
              fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      decoration: BoxDecoration(
        color: AppDesign.surfaceAlt,
        borderRadius: BorderRadius.circular(AppDesign.radiusLg),
        border: Border.all(color: AppDesign.border.withOpacity(0.3), width: 0.5),
      ),
      child: Center(
        child: Text(
          message,
          style: const TextStyle(
            color: AppDesign.textTertiary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  /// Builds a module card with title, description, badges, and action button
  Widget _buildModuleCard(TrainingModule module, {required bool isCompleted}) {
    // Determine status text and colors
    String statusText;
    Color statusColor;

    if (module.overallProgress >= 100) {
      statusText = 'Completed';
      statusColor = AppDesign.success;
    } else if (module.assessmentPassed && module.overallProgress < 100) {
      // assessment passed but content not done (or mixed state)
      statusText = 'Assessment Pending';
      statusColor = AppDesign.accent;
    } else {
      if (module.overallProgress > 0) {
        statusText = 'In Progress';
        statusColor = AppDesign.primaryLight;
      } else if (module.isLocked) {
        statusText = module.unlockInDays != null ? 'Scheduled' : 'Locked';
        statusColor = AppDesign.textTertiary;
      } else {
        statusText = 'Not Started';
        statusColor = AppDesign.textTertiary;
      }
    }

    // Fully completed modules get a subtle green left border
    final isFullyCompleted = module.overallProgress >= 100;

    return Opacity(
      opacity: module.isLocked ? 0.8 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: module.isLocked ? AppDesign.surfaceAlt.withOpacity(0.3) : AppDesign.cardBg,
          borderRadius: BorderRadius.circular(AppDesign.radiusLg),
          border: Border.all(
            color: isFullyCompleted
                ? AppDesign.success.withOpacity(0.3)
                : AppDesign.border.withOpacity(0.5),
            width: isFullyCompleted ? 1.0 : 0.5,
          ),
          boxShadow: module.isLocked ? [] : AppDesign.cardShadow,
        ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppDesign.radiusLg),
        child: InkWell(
          onTap: () {
              // Lock check: use backend-driven isLocked
            final isLocked = module.isLocked;
            
            if (isLocked) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                      'This module is not available yet. Complete the previous module first.'),
                  backgroundColor: Color(0xFFD4870E),
                ),
              );
              return;
            }
            _handleModuleTap(module);
          },
          borderRadius: BorderRadius.circular(AppDesign.radiusLg),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Day badge + Status badge row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: AppDesign.statusBadge(AppDesign.accent),
                      child: Text(
                        'Module ${module.module} • Day ${module.scheduledDay}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppDesign.textPrimary,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: AppDesign.statusBadge(statusColor),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (module.overallProgress >= 100) ...[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 12,
                              color: statusColor,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            statusText,
                            style: AppDesign.badgeLabel.copyWith(
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Builder(builder: (context) {
                  final isLocked = module.isLocked;
                  
                  if (isLocked) {
                    final isScheduled = module.unlockInDays != null;
                    final icon = isScheduled ? Icons.schedule_rounded : Icons.lock_outline_rounded;
                    
                    String text = 'Locked — this module is not yet available';
                    if (isScheduled) {
                      text = 'Unlocks in ${module.unlockInDays} days';
                      if (module.unlockDate != null) {
                        text += ' (${module.unlockDate})';
                      }
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isScheduled ? AppDesign.accent.withOpacity(0.1) : AppDesign.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppDesign.radiusSm),
                        border: Border.all(
                          color: isScheduled ? AppDesign.accent.withOpacity(0.3) : AppDesign.border.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 16, color: isScheduled ? AppDesign.accent : AppDesign.textTertiary),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              text,
                              style: TextStyle(
                                fontSize: 13,
                                color: isScheduled ? AppDesign.textPrimary : AppDesign.textTertiary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                }),

                // Title Row
                Text(
                  module.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppDesign.textPrimary,
                    letterSpacing: -0.2,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),

                // Description
                Text(
                  module.description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppDesign.textSecondary,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 14),

                // Content Type Badge and Action Button Row
                Row(
                  children: [
                    // Content Type Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: AppDesign.statusBadge(
                        _getContentTypeColor(module.contentType),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getContentTypeIcon(module.contentType),
                            size: 14,
                            color: _getContentTypeColor(module.contentType),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            module.contentType.toUpperCase(),
                            style: AppDesign.badgeLabel.copyWith(
                              color: _getContentTypeColor(module.contentType),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),

                    // Action Button
                    if (module.overallProgress >= 100)
                      // Completed: show a muted outlined review button
                      OutlinedButton.icon(
                        onPressed: () => _handleModuleTap(module),
                        icon: Icon(
                          Icons.replay_rounded,
                          size: 16,
                          color: AppDesign.success,
                        ),
                        label: Text(
                          'Review',
                          style: TextStyle(
                            color: AppDesign.success,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          side: BorderSide(
                            color: AppDesign.success.withOpacity(0.3),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDesign.radiusSm),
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
                            borderRadius: BorderRadius.circular(AppDesign.radiusSm),
                          ),
                        ),
                        child: Text(
                          module.assessmentPassed && module.overallProgress < 100
                              ? 'Take Assessment'
                              : module.overallProgress > 0
                                  ? 'Continue'
                                  : 'Start Training',
                          style: const TextStyle(fontSize: 13),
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

                  if (module.overallProgress >= 100) {
                    barColor = AppDesign.success;
                    progressLabel = '✓  Completed';
                    labelColor = AppDesign.success;
                  } else if (module.assessmentPassed && module.overallProgress < 100) {
                    barColor = AppDesign.accent;
                    progressLabel = 'Assessment Done · ${module.overallProgress}%';
                    labelColor = AppDesign.textPrimary;
                  } else {
                    barColor = AppDesign.accent;
                    progressLabel = module.overallProgress > 0
                        ? 'In Progress · ${module.overallProgress}%'
                        : 'Not Started';
                    labelColor = module.overallProgress > 0
                        ? AppDesign.accent
                        : AppDesign.textTertiary;
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppDesign.radiusXs),
                        child: LinearProgressIndicator(
                          // Single source of truth: backend overall_progress (0–100)
                          value: module.overallProgress / 100.0,
                          backgroundColor: AppDesign.surfaceAlt,
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 8),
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
      ),
    );
  }
}
