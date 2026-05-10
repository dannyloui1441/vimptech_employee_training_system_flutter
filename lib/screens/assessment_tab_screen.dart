import 'package:flutter/material.dart';
import '../models/training_module.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import '../utils/app_design.dart';
import 'assessment_screen.dart';
import 'assessment_review_screen.dart';

/// Assessment Tab Screen
///
/// Lists assessments grouped by module with lock/unlock status.
/// ALL status data comes from backend via SubjectService.
/// Review button visibility is based on module.assessmentPassed (backend),
/// NOT on notifier in-memory cache.
class AssessmentTabScreen extends StatefulWidget {
  final TrainingProgressNotifier progressNotifier;

  const AssessmentTabScreen({
    super.key,
    required this.progressNotifier,
  });

  @override
  State<AssessmentTabScreen> createState() => _AssessmentTabScreenState();
}

class _AssessmentTabScreenState extends State<AssessmentTabScreen> {
  List<TrainingModule> get _modules => SubjectService().modules;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assessments'),
        automaticallyImplyLeading: false,
      ),
      body: ListenableBuilder(
        listenable: TrainingProgressNotifier(),
        builder: (context, _) {
          final modules = _modules;
          final modulesByModule = <int, List<TrainingModule>>{};
          for (final module in modules) {
            final moduleNumber = module.module;
            modulesByModule.putIfAbsent(moduleNumber, () => []).add(module);
          }

          final sortedModules = modulesByModule.keys.toList()..sort();

          return RefreshIndicator(
            onRefresh: () async {
              await SubjectService().loadSubjects();
              widget.progressNotifier.refresh();
              if (mounted) setState(() {});
            },
            color: AppDesign.primary,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              itemCount: sortedModules.length,
              itemBuilder: (context, index) {
                final moduleNumber = sortedModules[index];
                final mods = modulesByModule[moduleNumber]!;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: _buildModuleSection(moduleNumber, mods),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildModuleSection(
      int moduleNumber, List<TrainingModule> modules) {
    final scheduledDay =
        modules.isNotEmpty ? modules.first.scheduledDay : null;
    final titleText = scheduledDay != null
        ? 'Module $moduleNumber • Day $scheduledDay'
        : 'Module $moduleNumber';

    return Container(
      decoration: AppDesign.cardDecoration,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: AppDesign.statusBadge(AppDesign.primary),
                  child: Text(
                    titleText,
                    style: TextStyle(
                      color: AppDesign.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Assessments',
                  style: AppDesign.sectionTitle,
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...modules.map((module) => _buildModuleTile(module)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleTile(TrainingModule module) {
    final moduleId = module.id;
    final title = module.title;

    // Determine status from backend fields
    final contentProgress = module.contentProgressPercent;
    final assessmentPassed = module.assessmentPassed;

    // PART 3: Review button visibility based on module.assessmentPassed (backend)
    // NOT based on notifier in-memory cache

    // Determine assessment status from backend
    // assessmentPassed == true → completed
    // contentProgress >= 100 && !assessmentPassed → unlocked (ready to take)
    // contentProgress < 100 → locked
    String statusText;
    Color statusColor;
    VoidCallback? onTapAction;

    if (assessmentPassed) {
      // COMPLETED — review available via backend API
      statusText = 'Completed';
      statusColor = AppDesign.success;
      onTapAction = () {
        // Navigate to review screen — data fetched from backend, not notifier
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AssessmentReviewScreen(
              moduleId: moduleId,
              moduleTitle: title,
            ),
          ),
        );
      };
    } else if (contentProgress >= 100 && !module.isLocked) {
      // UNLOCKED
      statusText = 'Start Assessment';
      statusColor = AppDesign.primaryLight;
      onTapAction = () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AssessmentScreen(
              moduleId: moduleId,
              moduleTitle: title,
              moduleNumber: module.module,
              scheduledDay: module.scheduledDay,
            ),
          ),
        ).then((_) => setState(() {}));
      };
    } else {
      // LOCKED
      final isScheduled = module.isLocked && module.unlockInDays != null;
      statusText = isScheduled ? 'Scheduled' : 'Locked';
      statusColor = AppDesign.textTertiary;
      onTapAction = () {
        final message = isScheduled
            ? 'Unlocks in ${module.unlockInDays} days'
            : 'Complete the module to unlock this assessment.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 2),
          ),
        );
      };
    }

    // Build the clean, simplified tile
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: assessmentPassed
            ? AppDesign.successLight
            : (contentProgress < 100 || module.isLocked)
                ? AppDesign.surfaceAlt.withOpacity(0.5)
                : AppDesign.surface,
        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
        border: Border.all(
          color: assessmentPassed
              ? AppDesign.success.withOpacity(0.2)
              : AppDesign.border.withOpacity(0.5),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title and status row
          Row(
            children: [
                  Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: AppDesign.textPrimary,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      module.type.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        color: AppDesign.textTertiary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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

          // For completed assessments, show review button (ALWAYS, not dependent on notifier)
          if (assessmentPassed) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: onTapAction,
                  icon: const Icon(Icons.rate_review_rounded, size: 16),
                  label: const Text('Review'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppDesign.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDesign.radiusSm),
                    ),
                  ),
                ),
              ],
            ),
          ]
          // For unlocked/locked assessments, make the whole tile tappable
          else ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: onTapAction,
              borderRadius: BorderRadius.circular(AppDesign.radiusSm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      (contentProgress >= 100 && !module.isLocked)
                          ? Icons.play_circle_outline_rounded
                          : (module.isLocked && module.unlockInDays != null)
                              ? Icons.schedule_rounded
                              : Icons.lock_outline_rounded,
                      color: statusColor,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      (contentProgress >= 100 && !module.isLocked)
                          ? 'Tap to start assessment'
                          : (module.isLocked && module.unlockInDays != null)
                              ? 'Unlocks in ${module.unlockInDays} days'
                              : 'Complete module to unlock',
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

}
