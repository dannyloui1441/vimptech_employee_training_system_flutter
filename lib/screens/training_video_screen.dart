import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart'
    as YTFlutter;
import 'package:youtube_player_iframe/youtube_player_iframe.dart' as YTIframe;
import '../services/assessment_unlock_service.dart';
import '../services/training_progress_notifier.dart';
import 'assessment_screen.dart';

class TrainingVideoScreen extends StatefulWidget {
  final String moduleId;
  final String videoUrl;
  final int? dayNumber;
  final String? moduleTitle;

  /// When true the YouTube video widget is hidden and an audio-style
  /// header is shown instead. All player logic and progress tracking
  /// remain completely unchanged.
  final bool isAudioMode;

  const TrainingVideoScreen({
    Key? key,
    required this.moduleId,
    this.videoUrl =
        'https://www.youtube.com/watch?v=bKueYVtV0eA&list=PL4cUxeGkcC9jLYyp2Aoh6hcWuxFDX6PBJ&index=3',
    this.dayNumber,
    this.moduleTitle,
    this.isAudioMode = false,
  }) : super(key: key);

  @override
  State<TrainingVideoScreen> createState() => _TrainingVideoScreenState();
}

class _TrainingVideoScreenState extends State<TrainingVideoScreen> {
  // Mobile player controller
  YTFlutter.YoutubePlayerController? _mobileController;

  // Web player controller
  YTIframe.YoutubePlayerController? _webController;

  // Progress tracking through shared notifier (reactive)
  final _progressNotifier = TrainingProgressNotifier();
  final _assessmentService = AssessmentUnlockService();
  bool _assessmentUnlocked = false;

  // Progress tracking variables
  double _currentPosition = 0.0;
  double _maxWatchedPosition = 0.0;
  double _totalDuration = 0.0;
  bool _isPlaying = false;
  bool _isInitialized = false;

  // Whether full video controls are unlocked (training content 100% watched)
  bool _isVideoUnlocked = false;

  // Timer for periodic progress updates
  Timer? _progressTimer;

  @override
  void initState() {
    super.initState();
    _assessmentUnlocked =
        _assessmentService.isAssessmentUnlocked(widget.moduleId);
    // Restore unlock state from persisted progress
    _isVideoUnlocked = _progressNotifier.isProgress100(widget.moduleId);
    _initializePlayer();
    _loadSavedProgress();
    _startProgressTracking();

    // Track this module as last viewed
    TrainingProgressNotifier().setLastViewedModule(widget.moduleId);
  }

  /// Loads any previously saved progress
  void _loadSavedProgress() {
    final savedProgress = _progressNotifier.getProgress(widget.moduleId);
    if (savedProgress != null) {
      setState(() {
        _maxWatchedPosition = savedProgress.watchedSeconds;
        _assessmentUnlocked =
            _assessmentService.isAssessmentUnlocked(widget.moduleId) ||
                savedProgress.isCompleted;
        // Restore unlock state — already completed modules get full controls
        _isVideoUnlocked = savedProgress.isCompleted ||
            _progressNotifier.isProgress100(widget.moduleId);
      });
      // Resume from last watched position after player initializes
      if (savedProgress.lastWatchedSecond > 0) {
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            _seekTo(savedProgress.lastWatchedSecond);
          }
        });
      }
    }
  }

  /// Extracts video ID from YouTube URL
  String _extractVideoId(String url) {
    final uri = Uri.parse(url);
    if (uri.host.contains('youtube.com')) {
      return uri.queryParameters['v'] ?? '';
    } else if (uri.host.contains('youtu.be')) {
      return uri.pathSegments.first;
    }
    return '';
  }

  /// Initializes the appropriate player based on platform
  void _initializePlayer() {
    final videoId = kIsWeb
        ? _extractVideoId(widget.videoUrl)
        : YTFlutter.YoutubePlayer.convertUrlToId(widget.videoUrl) ?? '';

    if (kIsWeb) {
      // Initialize web player
      _webController = YTIframe.YoutubePlayerController.fromVideoId(
        videoId: videoId,
        autoPlay: false,
        params: const YTIframe.YoutubePlayerParams(
          showControls: false, // We'll use custom controls
          showFullscreenButton: true,
          mute: false,
          enableCaption: true,
        ),
      );

      // Listen to web player state
      _webController!.listen((event) {
        if (!mounted) return;

        setState(() {
          _isPlaying = event.playerState == YTIframe.PlayerState.playing;
          _isInitialized = true;
        });

        // Update position when playing
        if (_isPlaying) {
          _updateCurrentPosition();
        }
      });
    } else {
      // Initialize mobile player
      _mobileController = YTFlutter.YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YTFlutter.YoutubePlayerFlags(
          autoPlay: false,
          mute: false,
          enableCaption: true,
          controlsVisibleAtStart: false, // We'll use custom controls
          hideControls: true,
        ),
      );

      // Listen to mobile player state
      _mobileController!.addListener(_onMobilePlayerUpdate);
    }
  }

  /// Handles mobile player updates
  void _onMobilePlayerUpdate() {
    if (!mounted || _mobileController == null) return;

    setState(() {
      _isPlaying = _mobileController!.value.isPlaying;
      _currentPosition = _mobileController!.value.position.inSeconds.toDouble();

      // Get total duration
      if (_totalDuration == 0 &&
          _mobileController!.metadata.duration.inSeconds > 0) {
        _totalDuration =
            _mobileController!.metadata.duration.inSeconds.toDouble();
      }

      // Update max watched position
      if (_currentPosition > _maxWatchedPosition) {
        _maxWatchedPosition = _currentPosition;
        _saveProgress();
      }

      // Check if video ended
      if (_mobileController!.value.playerState == YTFlutter.PlayerState.ended) {
        _handleVideoEnd();
      }

      _isInitialized = true;
    });
  }

  /// Updates current position for web player
  Future<void> _updateCurrentPosition() async {
    if (!mounted || _webController == null) return;

    try {
      final position = await _webController!.currentTime;
      final duration = await _webController!.duration;

      setState(() {
        _currentPosition = position;
        if (_totalDuration == 0) {
          _totalDuration = duration;
        }

        // Update max watched position
        if (_currentPosition > _maxWatchedPosition) {
          _maxWatchedPosition = _currentPosition;
          _saveProgress();
        }
      });
    } catch (e) {
      // Ignore errors during position updates
    }
  }

  /// Starts periodic progress tracking
  void _startProgressTracking() {
    _progressTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (_isPlaying) {
        if (kIsWeb) {
          _updateCurrentPosition();
        }
        _saveProgress();
      }
    });
  }

  /// Saves current progress to service (through notifier for reactivity)
  void _saveProgress() {
    if (_totalDuration > 0) {
      _progressNotifier.updateProgress(
        moduleId: widget.moduleId,
        watchedSeconds: _maxWatchedPosition,
        lastWatchedSecond: _currentPosition,
        totalDuration: _totalDuration,
      );

      // Detect first-time 100% completion mid-playback
      final nowComplete = _progressNotifier.isProgress100(widget.moduleId);
      if (nowComplete && !_isVideoUnlocked) {
        setState(() => _isVideoUnlocked = true);
        _showUnlockSnackbar();
      }
    }
  }

  /// Handles video end event - marks complete and unlocks assessment
  void _handleVideoEnd() {
    // Use shared notifier for reactivity across all tabs
    _progressNotifier.markModuleCompleted(widget.moduleId);
    setState(() {
      _assessmentUnlocked = true;
      _isVideoUnlocked = true;
    });
    // Show one-time unlock snackbar
    _showUnlockSnackbar();
  }

  /// Shows the one-time "controls unlocked" snackbar.
  /// Guards against re-showing using the notifier's per-module flag.
  void _showUnlockSnackbar() {
    if (!mounted) return;
    if (_progressNotifier.hasShownUnlockMessage(widget.moduleId)) return;

    _progressNotifier.markUnlockMessageShown(widget.moduleId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.lock_open, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Training video completed. You can now navigate freely.',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF26A69A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _saveProgress(); // Save final progress
    _mobileController?.dispose();
    _webController?.close();
    super.dispose();
  }

  void _openAssessment() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssessmentScreen(
          moduleId: widget.moduleId,
          moduleTitle: widget.moduleTitle ?? 'Training Assessment',
          dayNumber: widget.dayNumber ?? 0,
        ),
      ),
    );
  }

  /// Toggles play/pause
  void _togglePlayPause() {
    if (kIsWeb) {
      if (_isPlaying) {
        _webController?.pauseVideo();
      } else {
        _webController?.playVideo();
      }
    } else {
      if (_isPlaying) {
        _mobileController?.pause();
      } else {
        _mobileController?.play();
      }
    }
  }

  /// Seeks backward by 10 seconds
  void _seekBackward() {
    final newPosition = (_currentPosition - 10).clamp(0.0, _totalDuration);
    _seekTo(newPosition);
  }

  /// Seeks to a specific position (with restrictions)
  void _seekTo(double position) {
    // When unlocked: allow full seek anywhere in the video
    // When locked: restrict forward seeking beyond max watched position
    final allowedPosition = _isVideoUnlocked
        ? position.clamp(0.0, _totalDuration)
        : position.clamp(0.0, _maxWatchedPosition);

    if (kIsWeb) {
      _webController?.seekTo(seconds: allowedPosition);
    } else {
      _mobileController?.seekTo(Duration(seconds: allowedPosition.toInt()));
    }
  }

  /// Formats seconds to MM:SS
  String _formatTime(double seconds) {
    final duration = Duration(seconds: seconds.toInt());
    final minutes = duration.inMinutes;
    final secs = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isAudioMode ? 'Audio Training' : 'Training Video'),
        backgroundColor: widget.isAudioMode ? Colors.purple : Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // ── Audio mode: show header panel instead of video ──────────
          if (widget.isAudioMode)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              color: Colors.purple.shade50,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      color: Colors.purple.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isPlaying ? Icons.headphones : Icons.headphones_outlined,
                      size: 56,
                      color: Colors.purple.shade700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.moduleTitle ?? 'Audio Training',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (widget.dayNumber != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Day ${widget.dayNumber}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.purple.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  // Hidden players (keep logic running, out of view)
                  SizedBox(
                    height: 1,
                    child: Opacity(
                      opacity: 0,
                      child: kIsWeb
                          ? YTIframe.YoutubePlayer(
                              controller: _webController!,
                              aspectRatio: 16 / 9,
                            )
                          : YTFlutter.YoutubePlayer(
                              controller: _mobileController!,
                              showVideoProgressIndicator: false,
                            ),
                    ),
                  ),
                ],
              ),
            )
          // ── Normal video mode ──────────────────────────────────────
          else
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                color: Colors.black,
                child: Stack(
                  children: [
                    // Platform-specific player
                    if (kIsWeb)
                      YTIframe.YoutubePlayer(
                        controller: _webController!,
                        aspectRatio: 16 / 9,
                      )
                    else
                      YTFlutter.YoutubePlayer(
                        controller: _mobileController!,
                        showVideoProgressIndicator: false,
                      ),

                    // Custom controls overlay
                    if (_isInitialized) _buildCustomControls(),
                  ],
                ),
              ),
            ),

          // Content below video/audio
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.moduleTitle ??
                        (widget.isAudioMode
                            ? 'Audio Training'
                            : 'Flutter Tutorial Video'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.isAudioMode
                        ? 'Listen to this audio lesson to complete the module.'
                        : 'Watch this training video to learn Flutter basics.',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: widget.isAudioMode
                          ? Colors.purple.shade50
                          : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: widget.isAudioMode
                                  ? Colors.purple
                                  : Colors.blue,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.isAudioMode
                                    ? 'For training compliance, you cannot skip ahead beyond what you\'ve listened to.'
                                    : 'For training compliance, you cannot skip ahead beyond what you\'ve watched.',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Progress display — wrapped in ListenableBuilder so it
                        // updates live as updateProgress() / markModuleCompleted() fires
                        ListenableBuilder(
                          listenable: TrainingProgressNotifier(),
                          builder: (context, _) => Row(
                            children: [
                              const Icon(Icons.check_circle_outline,
                                  color: Colors.green, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Progress: ${TrainingProgressNotifier().getProgressPercentage(widget.moduleId).toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _assessmentUnlocked ? _openAssessment : null,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor:
                          widget.isAudioMode ? Colors.purple : null,
                      foregroundColor: widget.isAudioMode ? Colors.white : null,
                    ),
                    icon: const Icon(Icons.assignment_turned_in),
                    label: Text(
                      _assessmentUnlocked
                          ? 'Start Assessment'
                          : 'Assessment Locked',
                    ),
                  ),
                  const SizedBox(height: 12),
                  // DEV: Quick completion button for testing
                  OutlinedButton.icon(
                    onPressed: () {
                      // 1) Stop the timer so no future tick can overwrite state
                      _progressTimer?.cancel();
                      _progressTimer = null;

                      // 2) Force local state to 100% so any in-flight save is correct
                      setState(() {
                        _maxWatchedPosition =
                            _totalDuration > 0 ? _totalDuration : 100.0;
                        _currentPosition = _maxWatchedPosition;
                      });

                      // 3) Write 100% + isCompleted=true directly (bypasses guard
                      //    because we pass isCompleted=true, which markModuleCompleted
                      //    also does — but we need the real duration stored first)
                      final dur = _totalDuration > 0 ? _totalDuration : 100.0;
                      _progressNotifier.updateProgress(
                        moduleId: widget.moduleId,
                        watchedSeconds: dur,
                        lastWatchedSecond: dur,
                        totalDuration: dur,
                        isCompleted: true,
                      );

                      // 4) Seek video to end position
                      if (kIsWeb) {
                        _webController?.seekTo(seconds: dur);
                      } else {
                        _mobileController
                            ?.seekTo(Duration(seconds: dur.toInt()));
                      }

                      // 5) Mark complete + show unlock snackbar (single call)
                      _handleVideoEnd();

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('DEV: Module marked as completed!'),
                          backgroundColor: Colors.orange,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: Colors.orange,
                      side: const BorderSide(color: Colors.orange),
                    ),
                    icon: const Icon(Icons.developer_mode),
                    label: const Text('Mark as Completed (DEV)'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds custom video controls overlay
  Widget _buildCustomControls() {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.3),
              Colors.transparent,
              Colors.black.withOpacity(0.7),
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Progress bar
            _buildProgressBar(),

            // Control buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  // Time display
                  Text(
                    '${_formatTime(_currentPosition)} / ${_formatTime(_totalDuration)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Backward 10s button
                  IconButton(
                    onPressed: _seekBackward,
                    icon: const Icon(Icons.replay_10, color: Colors.white),
                    iconSize: 32,
                  ),

                  const SizedBox(width: 8),

                  // Play/Pause button
                  IconButton(
                    onPressed: _togglePlayPause,
                    icon: Icon(
                      _isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                    ),
                    iconSize: 40,
                  ),

                  const Spacer(),

                  // Fullscreen button (platform dependent)
                  if (!kIsWeb)
                    IconButton(
                      onPressed: () {
                        _mobileController?.toggleFullScreenMode();
                      },
                      icon: const Icon(Icons.fullscreen, color: Colors.white),
                      iconSize: 28,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the progress bar with seek restrictions
  Widget _buildProgressBar() {
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        if (_totalDuration == 0) return;

        final RenderBox box = context.findRenderObject() as RenderBox;
        final localPosition = details.localPosition.dx;
        final width = box.size.width;
        final seekPosition = (localPosition / width) * _totalDuration;

        // When unlocked: allow full scrubbing; when locked: cap at max watched
        final restrictedPosition = _isVideoUnlocked
            ? seekPosition.clamp(0.0, _totalDuration)
            : seekPosition.clamp(0.0, _maxWatchedPosition);
        _seekTo(restrictedPosition);
      },
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Background track
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Watched (available) track
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: _totalDuration > 0
                    ? (_maxWatchedPosition / _totalDuration).clamp(0.0, 1.0)
                    : 0.0,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),

            // Current position track
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: _totalDuration > 0
                    ? (_currentPosition / _totalDuration).clamp(0.0, 1.0)
                    : 0.0,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),

            // Current position handle
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: _totalDuration > 0
                    ? (_currentPosition / _totalDuration).clamp(0.0, 1.0)
                    : 0.0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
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
