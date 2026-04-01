import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../models/training_module.dart';
import '../services/module_service.dart';
import '../services/assessment_unlock_service.dart';
import '../services/training_progress_notifier.dart';
import 'assessment_screen.dart';
import 'training_video_screen.dart';
import 'pdf_viewer_screen.dart';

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
  final _progressNotifier = TrainingProgressNotifier();
  final _assessmentService = AssessmentUnlockService();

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

    // Track this module as last viewed
    TrainingProgressNotifier().setLastViewedModule(widget.moduleId);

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
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.info_outline, color: Color(0xFF3F51B5)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Training Programme Notice',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            content: const Text(
              'After successful completion of full material and passing the '
              'assessment only the pass certificate will be issued.',
              style: TextStyle(fontSize: 14, height: 1.5),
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
        _isAssessmentUnlocked =
            _assessmentService.isAssessmentUnlocked(module.id) ||
                _progressNotifier.isProgress100(module.id);
        _isLoading = false;
      });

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
          dayNumber: _module!.dayNumber,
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
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Loading module...',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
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
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              'Error Loading Module',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'An unknown error occurred',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFE8F5E9),
        border: Border(
          bottom: BorderSide(color: Color(0xFFA5D6A7), width: 1),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.menu_book, color: Color(0xFF388E3C), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Keep book and pen ready before you start your training. '
              'Send photo of notes to your trainer via WhatsApp after each '
              'training material session.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.green.shade800,
                height: 1.4,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _bannerDismissed = true),
            child: Icon(Icons.close, size: 18, color: Colors.green.shade700),
          ),
        ],
      ),
    );
  }

  /// Builds the module header
  Widget _buildModuleHeader() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        border: Border(
          bottom: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            _module!.title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Day ${_module!.dayNumber}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.blue[700],
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          // Description
          Text(
            _module!.description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[700],
                ),
          ),
          const SizedBox(height: 12),
          // Content Type Badge
          Row(
            children: [
              Icon(
                _getContentTypeIcon(_module!.contentType),
                size: 18,
                color: Colors.blue[700],
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _module!.contentType.toUpperCase(),
                  style: TextStyle(
                    color: Colors.blue[700],
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.grey[100],
      child: Row(
        children: [
          Icon(
            Icons.book,
            size: 16,
            color: Colors.grey[600],
          ),
          const SizedBox(width: 8),
          Text(
            'Page $_currentTextPage of $totalPages',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          // Progress percentage
          Text(
            '${((_currentTextPage / totalPages) * 100).toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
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
      padding: const EdgeInsets.all(16.0),
      child: Text(
        _module!.content,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              height: 1.6,
            ),
      ),
    );
  }

  /// Builds PDF content display - navigates to PDF viewer
  Widget _buildPdfContent() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.red[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.picture_as_pdf,
                size: 70,
                color: Colors.red[700],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _module!.title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'View this PDF document to complete the training module',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PdfViewerScreen(
                      moduleId: _module!.id,
                      pdfAssetPath: _module!.content,
                      title: _module!.title,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: Colors.blue[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.play_circle_filled,
                size: 100,
                color: Colors.blue[700],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Training Video',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Watch the video to complete this training module',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TrainingVideoScreen(
                      moduleId: widget.moduleId,
                      videoUrl: _module!.content,
                      dayNumber: _module?.dayNumber,
                      moduleTitle: _module?.title,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Watch Video'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: Colors.purple[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.headphones,
                size: 100,
                color: Colors.purple[700],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Audio Training',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Listen to the audio to complete this training module',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TrainingVideoScreen(
                      moduleId: widget.moduleId,
                      videoUrl: _module!.content,
                      dayNumber: _module?.dayNumber,
                      moduleTitle: _module?.title,
                      isAudioMode: true,
                    ),
                  ),
                ).then((_) {
                  // Refresh when returning
                  _loadModule();
                });
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Play Audio'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// DEV: Mark module as completed instantly for testing
  void _markAsCompletedDev() {
    if (_module == null) return;

    // Use shared notifier for reactivity across all tabs
    _progressNotifier.markModuleCompleted(_module!.id);

    setState(() {
      _isAssessmentUnlocked = true;
      _contentViewed = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('DEV: Module marked as completed!'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ),
    );
  }

  /// Builds assessment button
  Widget _buildAssessmentButton() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey[300]!),
        ),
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
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.quiz),
                    const SizedBox(width: 8),
                    Text(
                      _isAssessmentUnlocked
                          ? _getAssessmentButtonText()
                          : 'Assessment Locked',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // DEV: Quick completion button for testing
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _markAsCompletedDev,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.orange,
                  side: const BorderSide(color: Colors.orange),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.developer_mode),
                label: const Text(
                  'Mark as Completed (DEV)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
