import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../services/api_service.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import 'assessment_screen.dart';

/// PDF Viewer Screen
///
/// Displays a training PDF using SfPdfViewer.asset.
/// On open, sends progress=100 to the backend (PDFs are considered
/// complete once opened). Assessment unlock is backend-driven.
class PdfViewerScreen extends StatefulWidget {
  final String moduleId;

  /// Network URL to the PDF file
  final String pdfUrl;

  final String title;

  const PdfViewerScreen({
    Key? key,
    required this.moduleId,
    required this.pdfUrl,
    this.title = 'Training Document',
  }) : super(key: key);

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final PdfViewerController _pdfController = PdfViewerController();
  bool _assessmentUnlocked = false;
  bool _progressSent = false;

  @override
  void initState() {
    super.initState();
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
  }

  /// Marks PDF as viewed (100% complete) by sending to backend.
  Future<void> _markAsViewed() async {
    if (_progressSent) return;
    _progressSent = true;

    setState(() {
      _assessmentUnlocked = true;
    });

    // Resolve subjectId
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
            child: widget.pdfUrl.isEmpty
                ? const Center(
                    child: Text(
                      'PDF URL is missing or invalid.',
                      style: TextStyle(color: Colors.red),
                    ),
                  )
                : SfPdfViewer.network(
                    widget.pdfUrl,
                    controller: _pdfController,
                    enableDoubleTapZooming: true,
                    enableTextSelection: true,
                    onPageChanged: (details) {
                      final currentPage = details.newPageNumber;
                      final totalPages = _pdfController.pageCount;
                      if (currentPage == totalPages) {
                        _markAsViewed();
                      }
                    },
                  ),
          ),

          // ── Bottom action bar ─────────────────────────────────────────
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
                // Start Assessment button
                ElevatedButton.icon(
                  onPressed: _assessmentUnlocked
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AssessmentScreen(
                                moduleId: widget.moduleId,
                                moduleTitle: widget.title,
                                moduleNumber: null,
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
