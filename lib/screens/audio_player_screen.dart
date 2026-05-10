import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../services/api_service.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import 'assessment_screen.dart';

/// Audio Player Screen
///
/// Screen for playing audio training modules with controls:
/// - Play/Pause button
/// - 10-second backward seek
/// - Progress slider
/// - Current time / Total duration display
/// - Completion tracking when playback ends
/// ALL progress is backend-driven.
class AudioPlayerScreen extends StatefulWidget {
  final String moduleId;
  final String audioUrl;
  final int? moduleNumber;
  final int? scheduledDay;
  final String? moduleTitle;

  const AudioPlayerScreen({
    Key? key,
    required this.moduleId,
    required this.audioUrl,
    this.moduleNumber,
    this.scheduledDay,
    this.moduleTitle,
  }) : super(key: key);

  @override
  State<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends State<AudioPlayerScreen> {
  // Audio player instance
  late AudioPlayer _audioPlayer;

  // State variables
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  Duration _maxAllowedPosition = Duration.zero;
  bool _isPlaying = false;
  bool _isLoading = true;
  bool _assessmentUnlocked = false;
  String? _errorMessage;

  // Guard: prevent sending progress to backend more than once
  bool _progressSent = false;

  // Stream subscriptions
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();

    // Check backend state for existing completion
    final module = SubjectService()
        .modules
        .where((m) => m.id == widget.moduleId)
        .firstOrNull;
    _assessmentUnlocked =
        module != null && module.contentProgressPercent >= 100;
    
    if (_assessmentUnlocked) {
      _progressSent = true;
    }

    _initializeAudio();
  }

  /// Initializes audio player with the network URL
  Future<void> _initializeAudio() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    if (widget.audioUrl.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Audio URL is missing or invalid.";
        });
      }
      return;
    }

    try {
      // Load audio from network URL
      await _audioPlayer.setUrl(widget.audioUrl);

      // Listen to position changes
      _positionSubscription = _audioPlayer.positionStream.listen((position) {
        if (mounted) {
          setState(() {
            _currentPosition = position;
            // Track max listened position for anti-skip
            if (position > _maxAllowedPosition) {
              _maxAllowedPosition = position;
            }
          });
        }
      });

      // Listen to duration changes
      _durationSubscription = _audioPlayer.durationStream.listen((duration) {
        if (mounted && duration != null) {
          setState(() {
            _totalDuration = duration;
          });
        }
      });

      // Listen to player state changes
      _playerStateSubscription = _audioPlayer.playerStateStream.listen((state) {
        if (mounted) {
          setState(() {
            _isPlaying = state.playing;
          });

          // Check if playback completed
          if (state.processingState == ProcessingState.completed) {
            _handleAudioComplete();
          }
        }
      });

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load audio: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  /// Handles audio completion — sends progress to backend
  Future<void> _handleAudioComplete() async {
    setState(() {
      _assessmentUnlocked = true;
    });

    // Show completion message
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio training completed! Assessment unlocked.'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    }

    // Send progress to backend
    await _sendProgressToBackend();
  }

  /// Sends content_progress_percent = 100 to the backend.
  Future<void> _sendProgressToBackend() async {
    if (_progressSent) return;
    _progressSent = true;

    final modules = SubjectService().modules;
    final match = modules.where((m) => m.id == widget.moduleId).firstOrNull;
    final subjectId = match?.subjectId ?? ApiService().subjectId ?? '';

    try {
      await ApiService().updateModuleProgress(
        moduleId: widget.moduleId,
        subjectId: subjectId,
        progress: 100,
      );
      print('MEDIA COMPLETE → sending progress (moduleId: ${widget.moduleId})');

      await SubjectService().loadSubjects();
      TrainingProgressNotifier().refresh();
      print("PROGRESS SYNCED + UI REFRESHED");
      print("TRAINING PAGE REFRESHED");

    } catch (e) {
      print("Progress update failed: $e");
      
      // allow retry
      _progressSent = false;
    }
  }

  /// Toggles play/pause
  void _togglePlayPause() {
    if (_isPlaying) {
      _audioPlayer.pause();
    } else {
      _audioPlayer.play();
    }
  }

  /// Seeks backward by 10 seconds
  void _seekBackward() {
    final newPosition = _currentPosition - const Duration(seconds: 10);
    _audioPlayer
        .seek(newPosition < Duration.zero ? Duration.zero : newPosition);
  }

  /// Seeks to a specific position (with anti-skip restriction)
  void _seekTo(Duration position) {
    // Block forward seeks past max listened position
    if (position > _maxAllowedPosition) {
      print('AUDIO SEEK BLOCKED: attempted ${position.inSeconds}s, max allowed ${_maxAllowedPosition.inSeconds}s');
      return;
    }
    _audioPlayer.seek(position);
  }

  /// Formats duration to MM:SS
  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Opens assessment screen
  void _openAssessment() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssessmentScreen(
          moduleId: widget.moduleId,
          moduleTitle: widget.moduleTitle ?? 'Training Assessment',
          moduleNumber: widget.moduleNumber ?? 0,
          scheduledDay: widget.scheduledDay,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Audio Training'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? _buildLoadingState()
          : _errorMessage != null
              ? _buildErrorState()
              : _buildAudioPlayer(),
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
            'Loading audio...',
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
              'Error Loading Audio',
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
              onPressed: _initializeAudio,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the main audio player UI
  Widget _buildAudioPlayer() {
    final progressPercentage = _totalDuration.inSeconds > 0
        ? (_currentPosition.inSeconds / _totalDuration.inSeconds * 100)
        : 0.0;

    return Column(
      children: [
        // Audio visualization area
        Expanded(
          child: Container(
            color: Colors.purple.shade50,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Audio icon
                  Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      color: Colors.purple.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isPlaying ? Icons.headphones : Icons.headphones_outlined,
                      size: 80,
                      color: Colors.purple.shade700,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Module title
                  Text(
                    widget.moduleTitle ?? 'Audio Training',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Module ${widget.moduleNumber ?? '-'} • Day ${widget.scheduledDay ?? 1}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.purple.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Player controls section
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            children: [
              // Progress slider
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Colors.purple,
                  inactiveTrackColor: Colors.purple.shade100,
                  thumbColor: Colors.purple,
                  overlayColor: Colors.purple.withOpacity(0.2),
                ),
                child: Slider(
                  value: _currentPosition.inSeconds
                      .toDouble()
                      .clamp(0, _totalDuration.inSeconds.toDouble().clamp(1, double.infinity)),
                  min: 0,
                  max: _totalDuration.inSeconds
                      .toDouble()
                      .clamp(1, double.infinity),
                  onChanged: (value) {
                    final target = Duration(seconds: value.toInt());
                    _seekTo(target);
                  },
                ),
              ),

              // Time display
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(_currentPosition),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      _formatDuration(_totalDuration),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Control buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 10-second backward button
                  IconButton(
                    onPressed: _seekBackward,
                    icon: const Icon(Icons.replay_10),
                    iconSize: 40,
                    color: Colors.purple.shade700,
                  ),
                  const SizedBox(width: 24),

                  // Play/Pause button
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.purple,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: _togglePlayPause,
                      icon: Icon(
                        _isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                      ),
                      iconSize: 48,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                  const SizedBox(width: 64), // Balance the layout
                ],
              ),
              const SizedBox(height: 24),

              // Progress info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.purple.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Complete the audio to unlock the assessment',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.purple.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Progress percentage
              Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: Colors.green.shade600,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Progress: ${progressPercentage.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Assessment button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _assessmentUnlocked ? _openAssessment : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.assignment_turned_in),
                  label: Text(
                    _assessmentUnlocked
                        ? 'Start Assessment'
                        : 'Assessment Locked',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Mark as Completed button — sends to backend directly
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    _handleAudioComplete();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Module marked as completed!'),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.purple,
                    side: const BorderSide(color: Colors.purple),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text(
                    'Mark as Completed',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
