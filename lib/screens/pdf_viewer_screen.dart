import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../services/assessment_unlock_service.dart';
import '../services/training_progress_notifier.dart';
import 'assessment_screen.dart';

/// PDF Viewer Screen
///
/// Displays a training PDF using SfPdfViewer.asset.
/// Marks the module as 100% complete immediately on open (same as before).
/// All progress, assessment unlock, and DEV logic is preserved unchanged.
class PdfViewerScreen extends StatefulWidget {
  final String moduleId;

  /// Asset path to the PDF file, e.g. "assets/pdfs/02_-_Overview.pdf"
  final String pdfAssetPath;

  final String title;

  const PdfViewerScreen({
    Key? key,
    required this.moduleId,
    required this.pdfAssetPath,
    this.title = 'Training Document',
  }) : super(key: key);

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final _progressNotifier = TrainingProgressNotifier();
  final _assessmentUnlockService = AssessmentUnlockService();
  bool _assessmentUnlocked = false;

  @override
  void initState() {
    super.initState();
    _assessmentUnlocked =
        _assessmentUnlockService.isAssessmentUnlocked(widget.moduleId);
    // Track as last viewed immediately (no setState needed)
    TrainingProgressNotifier().setLastViewedModule(widget.moduleId);
    // Defer markAsViewed to after the first frame so setState is safe
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markAsViewed();
    });
  }

  /// Marks PDF as viewed (100% complete) via shared notifier.
  void _markAsViewed() {
    _progressNotifier.markModuleCompleted(widget.moduleId);
    setState(() {
      _assessmentUnlocked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ── AppBar ──────────────────────────────────────────────────────────
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF3F51B5),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Completion badge in app bar
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    color: Colors.greenAccent, size: 18),
                const SizedBox(width: 4),
                Text(
                  'Viewed',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.greenAccent[100],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      // ── Body: real PDF viewer ────────────────────────────────────────────
      body: Column(
        children: [
          // PDF occupies all available space
          Expanded(
            child: SfPdfViewer.asset(
              widget.pdfAssetPath,
              enableDoubleTapZooming: true,
              enableTextSelection: true,
            ),
          ),

          // ── Bottom action bar (assessment + DEV) ─────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Start Assessment button (unchanged logic)
                ElevatedButton.icon(
                  onPressed: _assessmentUnlocked
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AssessmentScreen(
                                moduleId: widget.moduleId,
                                moduleTitle: widget.title,
                                dayNumber: null,
                              ),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.assignment),
                  label: Text(
                    _assessmentUnlocked
                        ? 'Start Assessment'
                        : 'Assessment Locked',
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: const Color(0xFF3F51B5),
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                // DEV: Quick completion button (unchanged logic)
                OutlinedButton.icon(
                  onPressed: () {
                    _markAsViewed();
                    TrainingProgressNotifier()
                        .markModuleCompleted(widget.moduleId);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('DEV: Module marked as completed!'),
                        backgroundColor: Colors.orange,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    foregroundColor: Colors.orange,
                    side: const BorderSide(color: Colors.orange),
                  ),
                  icon: const Icon(Icons.developer_mode),
                  label: const Text('Mark as Completed (DEV)'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
