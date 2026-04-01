import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import 'training_video_screen.dart';
import 'pdf_viewer_screen.dart';

/// Dashboard Screen
///
/// Main home screen with card-based layout showing today's module,
/// training progress, recent activity, and quick actions.
class DashboardScreen extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final TrainingProgressNotifier progressNotifier;

  const DashboardScreen({
    super.key,
    this.userData,
    required this.progressNotifier,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// Gets user profile from userData
  UserProfile? get userProfile {
    if (widget.userData != null) {
      return UserProfile.fromJson(widget.userData!);
    }
    return null;
  }

  /// Gets all modules for the current user
  List<Map<String, dynamic>> get _modules {
    return SubjectService().getModulesAsMap();
  }

  /// Handles module tap - navigates to appropriate viewer
  void _handleModuleTap(Map<String, dynamic> module) {
    final moduleId = module['id'] as String;
    final contentType = module['contentType'] as String;
    final title = module['title'] as String;

    if (contentType.toLowerCase() == 'video') {
      // Navigate to video player
      final youtubeUrl =
          module['youtubeUrl'] as String? ?? module['content'] as String;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TrainingVideoScreen(
            moduleId: moduleId,
            videoUrl: youtubeUrl,
            dayNumber: module['dayNumber'] as int?,
            moduleTitle: title,
          ),
        ),
      );
      // No need to manually reload - parent ListenableBuilder will rebuild
    } else if (contentType.toLowerCase() == 'pdf') {
      // Navigate to PDF viewer
      final pdfAssetPath =
          module['pdfAssetPath'] as String? ?? module['content'] as String;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfViewerScreen(
            moduleId: moduleId,
            pdfAssetPath: pdfAssetPath,
            title: title,
          ),
        ),
      );
      // No need to manually reload - parent ListenableBuilder will rebuild
    } else if (contentType.toLowerCase() == 'audio') {
      // Audio modules use YouTube — route to video screen with audio mode
      final youtubeUrl =
          module['youtubeUrl'] as String? ?? module['content'] as String;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TrainingVideoScreen(
            moduleId: moduleId,
            videoUrl: youtubeUrl,
            dayNumber: module['dayNumber'] as int?,
            moduleTitle: title,
            isAudioMode: true,
          ),
        ),
      );
      // No need to manually reload - parent ListenableBuilder will rebuild
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Image.asset(
              'assets/images/vimptech_logo.png',
              height: 32,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            const Text('VimpTech Training App'),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: TrainingProgressNotifier(),
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeHeader(),
              const SizedBox(height: 20),
              _buildTodaysModule(),
              const SizedBox(height: 16),
              _buildTrainingProgress(),
              const SizedBox(height: 16),
              _buildRecentActivity(),
              const SizedBox(height: 16),
              _buildInsightCard(),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds welcome header
  Widget _buildWelcomeHeader() {
    final profile = userProfile;
    final greeting = _getGreeting();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$greeting ${profile?.name ?? 'There'}! 👋',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: Color(0xFF212121),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Let\'s continue your learning journey',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  /// Gets greeting based on time of day
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  /// Builds Today's Training Module card (PRIMARY FOCUS)
  Widget _buildTodaysModule() {
    if (_modules.isEmpty) {
      return Card(
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'No modules assigned',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
        ),
      );
    }

    // Get ordered module IDs
    final orderedModuleIds = _modules.map((m) => m['id'] as String).toList();

    // Get current active module (first NOT fully completed)
    final currentModuleId =
        widget.progressNotifier.getCurrentModuleId(orderedModuleIds);
    final todayModule = _modules.firstWhere(
      (m) => m['id'] == currentModuleId,
      orElse: () => _modules.first,
    );

    // Get module status for display
    final moduleStatus =
        widget.progressNotifier.getModuleStatus(todayModule['id']);
    String statusText;
    Color statusColor;
    switch (moduleStatus) {
      case ModuleStatus.completed:
        statusText = 'Completed';
        statusColor = const Color(0xFF4CAF50); // Success green
        break;
      case ModuleStatus.assessmentPending:
        statusText = 'Assessment Pending';
        statusColor = const Color(0xFF26A69A); // Teal accent
        break;
      case ModuleStatus.pending:
        final progress = widget.progressNotifier.getProgress(todayModule['id']);
        if (progress != null && progress.progressPercentage > 0) {
          statusText = 'In Progress';
          statusColor = const Color(0xFF3F51B5); // Primary indigo
        } else {
          statusText = 'Not Started';
          statusColor = const Color(0xFFFF9800); // Orange
        }
        break;
    }

    // Content type icon
    IconData contentIcon;
    switch (todayModule['contentType']?.toLowerCase()) {
      case 'video':
        contentIcon = Icons.play_circle_outline;
        break;
      case 'audio':
        contentIcon = Icons.headphones;
        break;
      case 'pdf':
      default:
        contentIcon = Icons.picture_as_pdf;
        break;
    }

    return Card(
      elevation: 4,
      shadowColor: Colors.black.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with icon
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3F51B5).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    contentIcon,
                    color: const Color(0xFF3F51B5),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Today's Training",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF757575),
                        ),
                      ),
                      Text(
                        'Day ${todayModule['dayNumber'] ?? '-'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF3F51B5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
            const SizedBox(height: 20),

            // Module Title
            Text(
              todayModule['title'] ?? 'Training Module',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF212121),
              ),
            ),
            const SizedBox(height: 8),

            // Description
            Text(
              todayModule['description'] ?? 'Complete this training module',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),

            // CTA Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _handleModuleTap(todayModule),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  moduleStatus == ModuleStatus.completed
                      ? 'Review Module'
                      : moduleStatus == ModuleStatus.assessmentPending
                          ? 'Take Assessment'
                          : statusText == 'In Progress'
                              ? 'Continue Training'
                              : 'Start Training',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds Training Progress card (SIMPLIFIED)
  Widget _buildTrainingProgress() {
    final completedCount = _modules
        .where((m) =>
            widget.progressNotifier.getProgress(m['id'])?.isCompleted ?? false)
        .length;
    final totalCount = _modules.length;
    final percentage =
        totalCount > 0 ? (completedCount / totalCount * 100).round() : 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF26A69A).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.trending_up,
                    color: Color(0xFF26A69A),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Overall Progress',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF212121),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: totalCount > 0 ? completedCount / totalCount : 0,
                backgroundColor: Colors.grey[200],
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 12),

            // Stats Text
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$completedCount of $totalCount modules completed',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF757575),
                  ),
                ),
                Text(
                  '$percentage%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4CAF50),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Builds Recent Activity card (SIMPLIFIED)
  Widget _buildRecentActivity() {
    // Find most recently completed module
    Map<String, dynamic>? recentModule;
    for (final module in _modules) {
      final progress = widget.progressNotifier.getProgress(module['id']);
      if (progress != null && progress.isCompleted) {
        recentModule = module;
        break; // Get first completed (most recent due to sorting)
      }
    }

    if (recentModule == null) {
      return const SizedBox.shrink(); // Hide if no recent activity
    }

    final assessmentResult =
        widget.progressNotifier.getAssessmentResult(recentModule['id']);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: Color(0xFF4CAF50),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Recent Activity',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF212121),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Module info
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recentModule['title'] ?? 'Module',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF212121),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Day ${recentModule['dayNumber'] ?? '-'} • Completed',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF757575),
                        ),
                      ),
                    ],
                  ),
                ),
                if (assessmentResult != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${assessmentResult.percentage.round()}%',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4CAF50),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Builds insight card with helpful information
  Widget _buildInsightCard() {
    final completedCount = _modules
        .where((m) =>
            widget.progressNotifier.getProgress(m['id'])?.isCompleted ?? false)
        .length;
    final totalCount = _modules.length;
    final remaining = totalCount - completedCount;

    if (remaining == 0 && totalCount > 0) {
      // All completed
      return Card(
        color: const Color(0xFF4CAF50).withOpacity(0.1),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Icon(
                Icons.emoji_events,
                color: Color(0xFF4CAF50),
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Congratulations! 🎉',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4CAF50),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'You\'ve completed all training modules!',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else if (remaining > 0) {
      // In progress
      return Card(
        color: const Color(0xFF3F51B5).withOpacity(0.05),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Icon(
                Icons.lightbulb_outline,
                color: Color(0xFF3F51B5),
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  remaining == 1
                      ? 'Just 1 more module to complete your training!'
                      : '$remaining modules remaining. Keep up the great work!',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF757575),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink(); // Hide if no modules
  }
}
