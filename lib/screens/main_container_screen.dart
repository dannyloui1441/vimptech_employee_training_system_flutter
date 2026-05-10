import 'dart:async';
import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'training_modules_screen.dart';
import 'progress_screen.dart';
import 'assessment_tab_screen.dart';
import '../services/training_progress_notifier.dart';
import '../services/subject_service.dart';
import '../services/api_service.dart';
import '../utils/app_design.dart';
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
      print('MAIN: waitForAuth completed, token ready');
    } on TimeoutException {
      print('MAIN: waitForAuth timed out');
      if (mounted) {
        setState(() {
          _isLoadingSubjects = false;
          _loadError = 'Session timed out. Please log in again.';
        });
      }
      return;
    } catch (e) {
      print('MAIN: waitForAuth error: $e');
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
      print('MAIN: subjects loaded successfully');
      if (mounted) setState(() => _isLoadingSubjects = false);
    } catch (e) {
      print('MAIN: loadSubjects failed: $e');
      if (mounted) {
        setState(() {
          _isLoadingSubjects = false;
          // Show error but stay on screen — user can retry without re-login
          _loadError = 'Failed to load training data.\n($e)';
        });
      }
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
           ? Center(
               child: Column(
                 mainAxisSize: MainAxisSize.min,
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
                     'Loading your training data...',
                     style: TextStyle(
                       fontSize: 15,
                       color: AppDesign.textTertiary,
                       fontWeight: FontWeight.w500,
                     ),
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
                         Container(
                           padding: const EdgeInsets.all(14),
                           decoration: AppDesign.iconContainer(AppDesign.error),
                           child: const Icon(Icons.error_outline_rounded,
                               size: 36, color: AppDesign.error),
                         ),
                         const SizedBox(height: 20),
                         Text(
                          _loadError!,
                           textAlign: TextAlign.center,
                           style: const TextStyle(
                             fontSize: 15,
                             color: AppDesign.textSecondary,
                             height: 1.4,
                           ),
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
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(
              color: AppDesign.accent,
              width: 1.5,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A1F36).withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          selectedItemColor: AppDesign.accent,
          unselectedItemColor: AppDesign.textTertiary,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Icon(Icons.home_outlined, size: 22),
              ),
              activeIcon: Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Icon(Icons.home_rounded, size: 22),
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Icon(Icons.school_outlined, size: 22),
              ),
              activeIcon: Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Icon(Icons.school_rounded, size: 22),
              ),
              label: 'Training',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Icon(Icons.bar_chart_outlined, size: 22),
              ),
              activeIcon: Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Icon(Icons.bar_chart_rounded, size: 22),
              ),
              label: 'Progress',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Icon(Icons.assignment_outlined, size: 22),
              ),
              activeIcon: Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Icon(Icons.assignment_rounded, size: 22),
              ),
              label: 'Assessment',
            ),
          ],
        ),
      ),
    );
  }
}
