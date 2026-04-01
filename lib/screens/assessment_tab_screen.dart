import 'package:flutter/material.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import 'assessment_screen.dart';
import 'assessment_review_screen.dart';

/// Assessment Tab Screen
///
/// Lists assessments grouped by day with lock/unlock status.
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
  late final List<Map<String, dynamic>> _modules =
      SubjectService().getModulesAsMap();

  @override
  Widget build(BuildContext context) {
    final modulesByDay = <int, List<Map<String, dynamic>>>{};
    for (final module in _modules) {
      final day = (module['dayNumber'] ?? 1) as int;
      modulesByDay.putIfAbsent(day, () => []).add(module);
    }

    final sortedDays = modulesByDay.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assessments'),
        automaticallyImplyLeading: false,
      ),
      body: ListenableBuilder(
        listenable: TrainingProgressNotifier(),
        builder: (context, _) => ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: sortedDays.length,
          itemBuilder: (context, index) {
            final day = sortedDays[index];
            final modules = modulesByDay[day]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildDaySection(day, modules),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDaySection(int day, List<Map<String, dynamic>> modules) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Day $day',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Assessments',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...modules.map((module) => _buildModuleTile(module)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleTile(Map<String, dynamic> module) {
    final moduleId = module['id'] as String;
    final title = module['title'] as String? ?? 'Module';
    final assessmentStatus =
        widget.progressNotifier.getAssessmentStatus(moduleId);
    final result = widget.progressNotifier.getAssessmentResult(moduleId);

    // Determine status text, colors, and navigation
    String statusText;
    Color statusColor;
    Color statusBgColor;
    VoidCallback? onTapAction;

    switch (assessmentStatus) {
      case AssessmentStatus.completed:
        statusText = 'Completed';
        statusColor = const Color(0xFF4CAF50);
        statusBgColor = const Color(0xFF4CAF50).withOpacity(0.1);
        // Navigate to review screen for completed assessments
        if (result != null) {
          onTapAction = () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AssessmentReviewScreen(
                  moduleId: moduleId,
                  moduleTitle: title,
                  result: result,
                ),
              ),
            );
          };
        }
        break;
      case AssessmentStatus.unlocked:
        statusText = 'Start Assessment';
        statusColor = const Color(0xFF3F51B5);
        statusBgColor = const Color(0xFF3F51B5).withOpacity(0.1);
        // Navigate to assessment screen for unlocked assessments
        onTapAction = () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AssessmentScreen(
                moduleId: moduleId,
                moduleTitle: title,
                dayNumber: module['dayNumber'] as int?,
              ),
            ),
          ).then((_) => setState(() {}));
        };
        break;
      case AssessmentStatus.locked:
        statusText = 'Locked';
        statusColor = Colors.grey;
        statusBgColor = Colors.grey.withOpacity(0.1);
        // Show snackbar for locked assessments
        onTapAction = () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Complete the module to unlock this assessment.'),
              duration: Duration(seconds: 2),
            ),
          );
        };
        break;
    }

    // Build the clean, simplified tile
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: assessmentStatus == AssessmentStatus.completed
            ? const Color(0xFF4CAF50).withOpacity(0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: assessmentStatus == AssessmentStatus.completed
              ? const Color(0xFF4CAF50).withOpacity(0.2)
              : Colors.grey.withOpacity(0.2),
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
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      module['type']?.toString().toUpperCase() ?? '',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),

          // For completed assessments, show score and review button
          if (assessmentStatus == AssessmentStatus.completed &&
              result != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                _buildResultBadge(
                  Icons.score,
                  'Score: ${result.score}/${result.total}',
                ),
                const SizedBox(width: 8),
                _buildResultBadge(
                  Icons.percent,
                  '${result.percentage.toStringAsFixed(1)}%',
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: onTapAction,
                  icon: const Icon(Icons.rate_review, size: 16),
                  label: const Text('Review'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(fontSize: 12),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ]
          // For unlocked/locked assessments, make the whole tile tappable
          else ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: onTapAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      assessmentStatus == AssessmentStatus.unlocked
                          ? Icons.play_circle_outline
                          : Icons.lock_outline,
                      color: statusColor,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      assessmentStatus == AssessmentStatus.unlocked
                          ? 'Tap to start assessment'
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

  Widget _buildResultBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.blue),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }
}
