import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../models/training_module.dart';
import '../services/module_service.dart';
import '../services/api_service.dart';
import '../services/subject_service.dart';
import '../utils/app_design.dart';
import 'assessment_screen.dart';
import 'training_video_screen.dart';
import 'pdf_viewer_screen.dart';
import 'audio_player_screen.dart';

/// Training Module Screen
///
/// Screen for viewing and completing a specific training module.
/// Supports multiple content types: text, PDF, video (YouTube), audio.
/// Includes progress tracking and assessment navigation.
class TrainingModuleScreen extends StatefulWidget {
  final String moduleId;
  final String moduleTitle;
  final String contentType;

  const TrainingModuleScreen({
    super.key,
    required this.moduleId,
    required this.moduleTitle,
    this.contentType = 'text',
  });

  @override
  State<TrainingModuleScreen> createState() => _TrainingModuleScreenState();
}

class _TrainingModuleScreenState extends State<TrainingModuleScreen> {
  // Module service for fetching data
  final _moduleService = ModuleService();

  // Static session flag — shown once per login across all module screens
  static bool _hasShownProgramNoticeThisSession = false;

  // Module data
  TrainingModule? _module;
  bool _isLoading = true;
  String? _errorMessage;

  // Progress tracking for text content
  final ScrollController _scrollController = ScrollController();
  int _currentTextPage = 1;
  bool _contentViewed = false;
  bool _isAssessmentUnlocked = false;

  // Reminder banner — dismissed per session only
  bool _bannerDismissed = false;

  // YouTube player controller
  YoutubePlayerController? _youtubeController;

  @override
  void initState() {
    super.initState();
    _loadModule();

    // Track scroll position for text content
    _scrollController.addListener(_onScroll);

    // Show one-time program notice on first module open
    _checkAndShowProgramNotice();
  }

  /// Shows the training program notice dialog once per session (every login).
  /// Static flag resets automatically on app restart.
  void _checkAndShowProgramNotice() {
    if (_hasShownProgramNoticeThisSession) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesign.radiusXl),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: AppDesign.iconContainer(AppDesign.primary),
                  child: const Icon(Icons.info_outline_rounded,
                      color: AppDesign.primary, size: 18),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Training Programme Notice',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppDesign.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            content: const Text(
              'After successful completion of full material and passing the '
              'assessment only the pass certificate will be issued.',
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppDesign.textSecondary,
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  _hasShownProgramNoticeThisSession = true;
                  Navigator.of(ctx).pop();
                },
                child: const Text('Understood'),
              ),
            ],
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _youtubeController?.dispose();
    super.dispose();
  }

  /// Loads module data from service
  Future<void> _loadModule() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final module = await _moduleService.fetchModule(widget.moduleId);
      setState(() {
        _module = module;
        _currentTextPage = module.currentPage ?? 1;
        _isAssessmentUnlocked = !module.isLocked && module.contentProgressPercent >= 100;
        _isLoading = false;
      });
      print('LOCK STATE → ${module.id} | locked=${module.isLocked}');

      // Initialize YouTube player if content type is video
      if (module.contentType == 'video') {
        _initializeYouTubePlayer();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load module: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  /// Initializes the YouTube player with the specified video URL
  void _initializeYouTubePlayer() {
    final videoId = YoutubePlayer.convertUrlToId(_module!.content);

    if (videoId != null) {
      _youtubeController = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: false,
          mute: false,
          enableCaption: true,
          controlsVisibleAtStart: true,
        ),
      );
    }
  }

  /// Tracks scroll position for text content progress
  void _onScroll() {
    if (_module?.contentType != 'text') return;

    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    if (maxScroll > 0) {
      final progress = currentScroll / maxScroll;
      final totalPages = _module?.totalPages ?? 1;
      final newPage = (progress * totalPages).ceil().clamp(1, totalPages);

      if (newPage != _currentTextPage) {
        setState(() {
          _currentTextPage = newPage;
          _contentViewed = progress > 0.5; // Consider viewed if scrolled 50%
        });
      }
    }
  }

  /// Handles content interaction (play button for audio)
  void _handleContentInteraction() {
    setState(() {
      _contentViewed = true;
    });

    // Show message based on content type
    final message = _module?.contentType == 'audio'
        ? 'Audio player would open here. For demo, content is considered viewed.'
        : 'Content opened.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Handles assessment button tap
  /// Navigates to Assessment Screen with module ID
  void _handleAssessmentAction() {
    if (_module == null) return;

    if (!_isAssessmentUnlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete the module to unlock the assessment.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssessmentScreen(
          moduleId: _module!.id,
          moduleTitle: _module!.title,
          moduleNumber: _module!.module,
          scheduledDay: _module!.scheduledDay,
        ),
      ),
    ).then((_) {
      // Refresh module data when returning from assessment
      _loadModule();
    });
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

  /// Gets assessment button text based on status
  String _getAssessmentButtonText() {
    switch (_module?.assessmentStatus) {
      case 'completed':
        return 'View Results';
      case 'in_progress':
        return 'Continue Assessment';
      case 'not_started':
      default:
        return 'Start Assessment';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          // Return whether the content was viewed when user goes back
          Navigator.of(context).pop(_contentViewed);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Training Module'),
        ),
        body: _isLoading
            ? _buildLoadingState()
            : _errorMessage != null
                ? _buildErrorState()
                : _buildModuleContent(),
      ),
    );
  }

  /// Builds loading state
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(AppDesign.primary),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Loading module...',
            style: TextStyle(
              fontSize: 15,
              color: AppDesign.textTertiary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds error state
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppDesign.iconContainer(AppDesign.error),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: AppDesign.error,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Error Loading Module',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppDesign.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'An unknown error occurred',
              style: const TextStyle(
                fontSize: 14,
                color: AppDesign.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadModule,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the main module content
  Widget _buildModuleContent() {
    if (_module == null) return _buildErrorState();

    if (_module!.isLocked) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppDesign.iconContainer(AppDesign.error),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 40,
                  color: AppDesign.error,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Module Locked',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppDesign.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This module is not yet available for you.',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppDesign.textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Reminder banner — shown every session, dismissible
        if (!_bannerDismissed) _buildReminderBanner(),

        // Module Header
        _buildModuleHeader(),

        // Progress Indicator (for text content)
        if (_module!.contentType == 'text' && _module!.totalPages != null)
          _buildProgressIndicator(),

        // Training Content Display
        Expanded(
          child: _buildContentDisplay(),
        ),

        // Assessment Button
        _buildAssessmentButton(),
      ],
    );
  }

  /// Builds the dismissible reminder banner shown at the top of every module.
  Widget _buildReminderBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppDesign.successLight,
        border: Border(
          bottom: BorderSide(color: AppDesign.success.withOpacity(0.2), width: 1),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.menu_book_rounded, color: AppDesign.success, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Keep book and pen ready before you start your training. '
              'Send photo of notes to your trainer via WhatsApp after each '
              'training material session.',
              style: TextStyle(
                fontSize: 12,
                color: AppDesign.success,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _bannerDismissed = true),
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(Icons.close_rounded, size: 18, color: AppDesign.success),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the module header
  Widget _buildModuleHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppDesign.primarySoft,
        border: Border(
          bottom: BorderSide(color: AppDesign.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            _module!.title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppDesign.textPrimary,
              letterSpacing: -0.3,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Module ${_module!.module} • Day ${_module!.scheduledDay}',
            style: TextStyle(
              fontSize: 14,
              color: AppDesign.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          // Description
          Text(
            _module!.description,
            style: const TextStyle(
              fontSize: 14,
              color: AppDesign.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          // Content Type Badge
          Row(
            children: [
              Icon(
                _getContentTypeIcon(_module!.contentType),
                size: 16,
                color: AppDesign.primary,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: AppDesign.statusBadge(AppDesign.primary),
                child: Text(
                  _module!.contentType.toUpperCase(),
                  style: TextStyle(
                    color: AppDesign.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Builds progress indicator for text content
  Widget _buildProgressIndicator() {
    final totalPages = _module!.totalPages ?? 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: AppDesign.surface,
      child: Row(
        children: [
          Icon(
            Icons.book_rounded,
            size: 16,
            color: AppDesign.textTertiary,
          ),
          const SizedBox(width: 10),
          Text(
            'Page $_currentTextPage of $totalPages',
            style: const TextStyle(
              fontSize: 13,
              color: AppDesign.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          // Progress percentage
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: AppDesign.statusBadge(AppDesign.primary),
            child: Text(
              '${((_currentTextPage / totalPages) * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                fontSize: 12,
                color: AppDesign.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds content display based on content type
  Widget _buildContentDisplay() {
    switch (_module!.contentType.toLowerCase()) {
      case 'text':
        return _buildTextContent();
      case 'pdf':
        return _buildPdfContent();
      case 'video':
        return _buildVideoContent();
      case 'audio':
        return _buildAudioContent();
      default:
        return _buildTextContent();
    }
  }

  /// Builds text content display
  Widget _buildTextContent() {
    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.all(20),
      child: Text(
        _module!.content,
        style: const TextStyle(
          fontSize: 15,
          height: 1.7,
          color: AppDesign.textPrimary,
        ),
      ),
    );
  }

  /// Builds PDF content display - navigates to PDF viewer
  Widget _buildPdfContent() {
    final url = _module!.mediaUrl;

    if (url == null || url.isEmpty) {
      return const Center(
        child: Text(
          "Media URL is missing or invalid",
          style: TextStyle(color: AppDesign.error),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppDesign.errorLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                size: 56,
                color: AppDesign.error,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              _module!.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppDesign.textPrimary,
                letterSpacing: -0.3,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'View this PDF document to complete the training module',
              style: TextStyle(
                fontSize: 14,
                color: AppDesign.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PdfViewerScreen(
                      moduleId: _module!.id,
                      pdfUrl: url,
                      title: _module!.title,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Open PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFCC4444),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds video content display with navigation to video player
  Widget _buildVideoContent() {
    final url = _module!.mediaUrl;

    if (url == null || url.isEmpty) {
      return const Center(
        child: Text(
          "Media URL is missing or invalid",
          style: TextStyle(color: AppDesign.error),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: AppDesign.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.play_circle_filled_rounded,
                size: 72,
                color: AppDesign.primary,
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Training Video',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppDesign.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Watch the video to complete this training module',
              style: TextStyle(
                fontSize: 14,
                color: AppDesign.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TrainingVideoScreen(
                      moduleId: widget.moduleId,
                      videoUrl: url,
                      moduleNumber: _module?.module,
                      scheduledDay: _module?.scheduledDay,
                      moduleTitle: _module?.title,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Watch Video'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds audio content display - navigates to audio player
  Widget _buildAudioContent() {
    final url = _module!.mediaUrl;

    if (url == null || url.isEmpty) {
      return const Center(
        child: Text(
          "Media URL is missing or invalid",
          style: TextStyle(color: AppDesign.error),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: const Color(0xFFF0E6F6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.headphones_rounded,
                size: 72,
                color: Color(0xFF7B4FB0),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Audio Training',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppDesign.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Listen to the audio to complete this training module',
              style: TextStyle(
                fontSize: 14,
                color: AppDesign.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AudioPlayerScreen(
                      moduleId: widget.moduleId,
                      audioUrl: url,
                      moduleNumber: _module?.module,
                      scheduledDay: _module?.scheduledDay,
                      moduleTitle: _module?.title,
                    ),
                  ),
                ).then((_) {
                  // Refresh when returning
                  _loadModule();
                });
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Play Audio'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7B4FB0),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mark module as completed
  Future<void> _markAsCompleted() async {
    if (_module == null) return;

    setState(() => _isLoading = true);

    try {
      await ApiService().updateModuleProgress(
        moduleId: _module!.id,
        subjectId: _module!.subjectId ?? '',
        progress: 100,
      );
      print('CONTENT COMPLETED → PROGRESS SENT (Mark as Completed button)');

      // Refresh topics from backend to get updated overall_progress
      await SubjectService().loadSubjects();
      print("PROGRESS SYNCED + UI REFRESHED");

      if (mounted) {
        setState(() {
          _isAssessmentUnlocked = true;
          _contentViewed = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Module marked as completed!'),
            backgroundColor: Color(0xFF1B8A4A),
            duration: Duration(seconds: 2),
          ),
        );

        // Reload module from updated cache
        await _loadModule();
      }
    } catch (e) {
      print("Progress update failed: $e");
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to mark as completed: $e')),
        );
      }
    }
  }

  /// Builds assessment button
  Widget _buildAssessmentButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppDesign.border),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A1F36).withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    _isAssessmentUnlocked ? _handleAssessmentAction : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.quiz_rounded, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      _isAssessmentUnlocked
                          ? _getAssessmentButtonText()
                          : 'Assessment Locked',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Mark as completed button
            if ((_module?.contentProgressPercent ?? 0) < 100)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _markAsCompleted,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesign.primaryLight,
                    side: BorderSide(color: AppDesign.primaryLight.withOpacity(0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: const Text(
                    'Mark as Completed',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
