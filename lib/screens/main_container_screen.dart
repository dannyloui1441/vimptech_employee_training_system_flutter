import 'dart:async';
import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'training_modules_screen.dart';
import 'progress_screen.dart';
import 'assessment_tab_screen.dart';
import '../services/training_progress_notifier.dart';
import '../services/subject_service.dart';
import '../services/api_service.dart';
import '../widgets/app_intro_dialog.dart';

/// Main Container Screen with 4-Tab Bottom Navigation
///
/// Home, Training, Progress, Assessment tabs with IndexedStack
/// Uses TrainingProgressNotifier to sync state across all tabs.
class MainContainerScreen extends StatefulWidget {
  final Map<String, dynamic>? userData;

  const MainContainerScreen({
    super.key,
    this.userData,
  });

  @override
  State<MainContainerScreen> createState() => _MainContainerScreenState();
}

class _MainContainerScreenState extends State<MainContainerScreen> {
  int _currentIndex = 0;

  // Shared progress notifier for all tabs
  final _progressNotifier = TrainingProgressNotifier();

  // Session-only flag — resets every login automatically
  bool _hasShownIntroThisSession = false;

  // Subject loading state
  bool _isLoadingSubjects = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _checkAndShowIntro();
    _initSubjects();
  }

  /// Guards against calling the API before auth is ready.
  ///
  /// Awaits [ApiService.waitForAuth] — which returns immediately if a token
  /// is already present, or blocks (event-driven, no polling) until
  /// [setAuth] signals readiness. Includes a 10-second timeout.
  Future<void> _initSubjects() async {
    try {
      await ApiService().waitForAuth();
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _isLoadingSubjects = false;
          _loadError = 'Session timed out. Please log in again.';
        });
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingSubjects = false;
          _loadError = 'Authentication error. Please log in again.';
        });
      }
      return;
    }
    await _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    try {
      await SubjectService().loadSubjects();
      if (mounted) setState(() => _isLoadingSubjects = false);
    } catch (e) {
      if (mounted)
        setState(() {
          _isLoadingSubjects = false;
          _loadError = 'Failed to load training data. Please restart the app.';
        });
    }
  }

  /// Shows the 3-step app intro dialog once per session (every login).
  void _checkAndShowIntro() {
    if (_hasShownIntroThisSession) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AppIntroDialog(
            onDismissed: () {
              setState(() => _hasShownIntroThisSession = true);
            },
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoadingSubjects
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Loading your training data...',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            )
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          _loadError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isLoadingSubjects = true;
                              _loadError = null;
                            });
                            _loadSubjects();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListenableBuilder(
                  listenable: _progressNotifier,
                  builder: (context, child) {
                    // Rebuild all tabs when notifier changes
                    return IndexedStack(
                      index: _currentIndex,
                      children: [
                        DashboardScreen(
                          userData: widget.userData,
                          progressNotifier: _progressNotifier,
                        ),
                        TrainingModulesScreen(
                          progressNotifier: _progressNotifier,
                        ),
                        ProgressScreen(
                          employeeId: widget.userData?['id'],
                          progressNotifier: _progressNotifier,
                        ),
                        AssessmentTabScreen(
                          progressNotifier: _progressNotifier,
                        ),
                      ],
                    );
                  },
                ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.school),
            label: 'Training',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Progress',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: 'Assessment',
          ),
        ],
      ),
    );
  }
}
