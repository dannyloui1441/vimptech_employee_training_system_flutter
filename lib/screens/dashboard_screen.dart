import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../services/api_service.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import '../utils/app_design.dart';
import 'training_video_screen.dart';
import 'pdf_viewer_screen.dart';
import 'audio_player_screen.dart';
import 'profile_screen.dart';
import '../models/training_module.dart';

/// Dashboard Screen
///
/// Main home screen with card-based layout showing today's module,
/// training progress, recent activity, and quick actions.
/// ALL progress data comes from backend via SubjectService.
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
  /// Gets user profile from userData (passed from login or restored from storage)
  UserProfile? get userProfile {
    final data = widget.userData ?? ApiService().userData;
    if (data != null) {
      return UserProfile.fromJson(data);
    }
    return null;
  }

  /// Gets all modules for the current user
  List<TrainingModule> get _modules {
    return SubjectService().modules;
  }

  /// Handles module tap - navigates to appropriate viewer
  void _handleModuleTap(TrainingModule module) {
    if (module.isLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Locked — this module is not yet available'),
          backgroundColor: Color(0xFFD4870E),
        ),
      );
      return;
    }

    final moduleId = module.id;
    final contentType = module.contentType;
    final title = module.title;

    if (contentType.toLowerCase() == 'video') {
      // Navigate to video player
      final youtubeUrl = module.mediaUrl ?? '';
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TrainingVideoScreen(
            moduleId: moduleId,
            videoUrl: youtubeUrl,
            moduleNumber: module.module,
            scheduledDay: module.scheduledDay,
            moduleTitle: title,
          ),
        ),
      );
    } else if (contentType.toLowerCase() == 'pdf') {
      // Navigate to PDF viewer
      final pdfUrl = module.mediaUrl ?? '';
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfViewerScreen(
            moduleId: moduleId,
            pdfUrl: pdfUrl,
            title: title,
          ),
        ),
      );
    } else if (contentType.toLowerCase() == 'audio') {
      // Navigate to audio player
      final audioUrl = module.mediaUrl ?? '';
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AudioPlayerScreen(
            moduleId: moduleId,
            audioUrl: audioUrl,
            moduleNumber: module.module,
            scheduledDay: module.scheduledDay,
            moduleTitle: title,
          ),
        ),
      );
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
              height: 30,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            const Text('VimpTech'),
          ],
        ),
        actions: [
          // Profile button
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfileScreen(),
                  ),
                );
              },
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.25),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    _getProfileInitials(),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: TrainingProgressNotifier(),
        builder: (context, _) => RefreshIndicator(
          onRefresh: () async {
            await SubjectService().loadSubjects();
            widget.progressNotifier.refresh();
            if (mounted) setState(() {});
          },
          color: AppDesign.accent,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildWelcomeHeader(),
                const SizedBox(height: 24),
                _buildTodaysModule(),
                const SizedBox(height: 18),
                _buildTrainingProgress(),
                const SizedBox(height: 18),
                _buildRecentActivity(),
                const SizedBox(height: 18),
                _buildInsightCard(),
              ],
            ),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$greeting,',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppDesign.textTertiary,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${profile?.name ?? 'There'} 👋',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppDesign.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Continue your learning journey',
            style: TextStyle(
              fontSize: 13,
              color: AppDesign.textTertiary,
              letterSpacing: 0.1,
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

  /// Gets initials from profile name for the avatar button
  String _getProfileInitials() {
    final name = userProfile?.name ?? '';
    if (name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  /// Builds Today's Training Module card (PRIMARY FOCUS)
  Widget _buildTodaysModule() {
    if (_modules.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: AppDesign.cardDecoration,
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 40,
                color: AppDesign.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                'No modules assigned',
                style: TextStyle(
                  color: AppDesign.textTertiary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Get current active module (first NOT fully completed — backend-driven)
    final todayModule = _modules.firstWhere(
      (m) => m.overallProgress < 100,
      orElse: () => _modules.last,
    );

    // Determine status from backend fields
    final overallProgress = todayModule.overallProgress;
    final assessmentPassed = todayModule.assessmentPassed;
    final contentProgress = todayModule.contentProgressPercent;

    String statusText;
    Color statusColor;

    if (overallProgress >= 100) {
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
      statusColor = AppDesign.warning;
    }

    // Content type icon
    IconData contentIcon;
    switch (todayModule.contentType.toLowerCase()) {
      case 'video':
        contentIcon = Icons.play_circle_outline;
        break;
      case 'audio':
        contentIcon = Icons.headphones_rounded;
        break;
      case 'pdf':
      default:
        contentIcon = Icons.picture_as_pdf_rounded;
        break;
    }

    return Container(
      decoration: AppDesign.cardDecorationElevated,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with icon
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppDesign.primarySoft,
                    borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                  ),
                  child: Icon(
                    contentIcon,
                    color: AppDesign.accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "TODAY'S TRAINING",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppDesign.textTertiary,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Module ${todayModule.module} • Day ${todayModule.scheduledDay}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppDesign.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: AppDesign.statusBadge(statusColor),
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
              todayModule.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppDesign.textPrimary,
                letterSpacing: -0.3,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),

            // Description
            Text(
              todayModule.description.isEmpty ? 'Complete this training module' : todayModule.description,
              style: TextStyle(
                fontSize: 13,
                color: AppDesign.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),

            // CTA Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _handleModuleTap(todayModule),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: isLocked ? AppDesign.surfaceAlt : AppDesign.accent,
                  foregroundColor: isLocked ? AppDesign.textTertiary : AppDesign.primary,
                  elevation: isLocked ? 0 : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                    side: isLocked ? BorderSide(color: AppDesign.border) : BorderSide.none,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isLocked
                          ? (todayModule.unlockInDays != null ? Icons.schedule_rounded : Icons.lock_outline_rounded)
                          : overallProgress >= 100
                              ? Icons.replay_rounded
                              : statusText == 'Assessment Pending'
                                  ? Icons.quiz_rounded
                                  : Icons.play_arrow_rounded,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isLocked
                          ? (todayModule.unlockInDays != null ? 'Unlocks in ${todayModule.unlockInDays} days' : 'Locked')
                          : overallProgress >= 100
                              ? 'Review Module'
                              : statusText == 'Assessment Pending'
                                  ? 'Take Assessment'
                                  : statusText == 'In Progress'
                                      ? 'Continue Training'
                                      : 'Start Training',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds Training Progress card — BACKEND ONLY
  Widget _buildTrainingProgress() {
    final allModules = _modules;
    final totalCount = allModules.length;
    final completedCount = allModules
        .where((m) => m.overallProgress >= 100)
        .length;
    final percentage =
        totalCount > 0 ? (completedCount / totalCount * 100).round() : 0;

    return Container(
      decoration: AppDesign.cardDecoration,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: AppDesign.iconContainer(AppDesign.accent),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: AppDesign.accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Overall Progress',
                style: AppDesign.sectionTitle,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: AppDesign.statusBadge(
                  percentage >= 100 ? AppDesign.success : AppDesign.accent,
                ),
                child: Text(
                  '$percentage%',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: percentage >= 100 ? AppDesign.success : AppDesign.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDesign.radiusXs),
            child: LinearProgressIndicator(
              value: totalCount > 0 ? completedCount / totalCount : 0,
              backgroundColor: AppDesign.surfaceAlt,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppDesign.accent),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 12),

          // Stats Text
          Text(
            '$completedCount of $totalCount modules completed',
            style: const TextStyle(
              fontSize: 13,
              color: AppDesign.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds Recent Activity card — BACKEND ONLY
  Widget _buildRecentActivity() {
    // Find most recently completed module (backend-driven)
    TrainingModule? recentModule;
    for (final module in _modules) {
      if (module.overallProgress >= 100) {
        recentModule = module;
        break; // Get first completed
      }
    }

    if (recentModule == null) {
      return const SizedBox.shrink(); // Hide if no recent activity
    }

    return Container(
      decoration: AppDesign.cardDecoration,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: AppDesign.iconContainer(AppDesign.success),
                child: const Icon(
                  Icons.check_circle_outline_rounded,
                  color: AppDesign.success,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Recent Activity',
                style: AppDesign.sectionTitle,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Module info
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppDesign.surface,
              borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recentModule.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppDesign.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Module ${recentModule.module} • Completed',
                        style: AppDesign.caption,
                      ),
                    ],
                  ),
                ),
                // Show completed badge from backend data (not notifier)
                if (recentModule.assessmentPassed)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: AppDesign.statusBadge(AppDesign.success),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_rounded,
                            size: 13, color: AppDesign.success),
                        SizedBox(width: 4),
                        Text(
                          'Passed',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppDesign.success,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds insight card with helpful information
  Widget _buildInsightCard() {
    final completedCount = _modules
        .where((m) => m.overallProgress >= 100)
        .length;
    final totalCount = _modules.length;
    final remaining = totalCount - completedCount;

    if (remaining == 0 && totalCount > 0) {
      // All completed
      return Container(
        decoration: AppDesign.tintedContainer(AppDesign.success),
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppDesign.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppDesign.radiusMd),
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: AppDesign.success,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Congratulations! 🎉',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppDesign.success,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'You\'ve completed all training modules!',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppDesign.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else if (remaining > 0) {
      // In progress
      return Container(
        decoration: AppDesign.tintedContainer(AppDesign.primary),
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppDesign.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(AppDesign.radiusMd),
              ),
              child: const Icon(
                Icons.lightbulb_outline_rounded,
                color: AppDesign.accent,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                remaining == 1
                    ? 'Just 1 more module to complete your training!'
                    : '$remaining modules remaining. Keep up the great work!',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppDesign.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink(); // Hide if no modules
  }
}
