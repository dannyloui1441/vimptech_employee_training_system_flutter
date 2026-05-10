import 'package:flutter/material.dart';
import '../models/assessment_result.dart';

/// Assessment Result Screen
///
/// Displays the assessment result after submission.
class AssessmentResultScreen extends StatefulWidget {
  final AssessmentResult result;
  final String moduleTitle;
  final int? moduleNumber;
  final int? scheduledDay;

  const AssessmentResultScreen({
    super.key,
    required this.result,
    required this.moduleTitle,
    this.moduleNumber,
    this.scheduledDay,
  });

  @override
  State<AssessmentResultScreen> createState() => _AssessmentResultScreenState();
}

class _AssessmentResultScreenState extends State<AssessmentResultScreen> {
  @override
  void initState() {
    super.initState();
    // Show success snackbar after first frame if assessment was passed
    if (widget.result.passed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Module completed successfully!',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF4CAF50),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.moduleNumber != null
              ? 'Module ${widget.moduleNumber} Result'
              : 'Assessment Result'),
          automaticallyImplyLeading: false,
          backgroundColor: widget.result.passed ? Colors.green : Colors.red,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Result icon and status
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Pass/Fail icon
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.result.passed
                              ? Colors.green.withOpacity(0.1)
                              : Colors.red.withOpacity(0.1),
                        ),
                        child: Icon(
                          widget.result.passed
                              ? Icons.check_circle_outline
                              : Icons.cancel_outlined,
                          size: 80,
                          color:
                              widget.result.passed ? Colors.green : Colors.red,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Pass/Fail text
                      Text(
                        widget.result.passed ? 'PASSED' : 'FAILED',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color:
                              widget.result.passed ? Colors.green : Colors.red,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Module title
                      Text(
                        widget.moduleTitle,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.grey[600],
                                ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      // Score card
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            // Score
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.score, color: Colors.blue),
                                const SizedBox(width: 8),
                                Text(
                                  'Score: ${widget.result.scoreText}',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Percentage
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.percent, color: Colors.blue),
                                const SizedBox(width: 8),
                                Text(
                                  'Percentage: ${widget.result.percentageText}',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Guidance text
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: widget.result.passed
                              ? Colors.green.withOpacity(0.1)
                              : Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: widget.result.passed
                                ? Colors.green.shade200
                                : Colors.orange.shade200,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              widget.result.passed
                                  ? Icons.thumb_up_alt_outlined
                                  : Icons.refresh_outlined,
                              color: widget.result.passed
                                  ? Colors.green[700]
                                  : Colors.orange[700],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.result.passed
                                    ? 'Congratulations! You may proceed to the next module.'
                                    : 'Please rewatch the training module and try again.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: widget.result.passed
                                      ? Colors.green[700]
                                      : Colors.orange[700],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Return button
                ElevatedButton(
                  onPressed: () {
                    // Pop back to the main screen (before assessment)
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        widget.result.passed ? Colors.green : Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    widget.result.passed
                        ? 'Continue to Home'
                        : 'Return to Training',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
