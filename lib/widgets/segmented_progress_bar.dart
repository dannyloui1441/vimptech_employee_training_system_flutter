import 'package:flutter/material.dart';

/// Segmented Progress Bar Widget
///
/// A single progress bar visually split into two halves:
/// - Left half (0-50%): Training progress (fills gradually)
/// - Right half (50-100%): Assessment progress (0 or 50%)
///
/// Features:
/// - Spans FULL width of parent container
/// - Subtle midpoint divider at 50%
/// - Same color family for visual cohesion
/// - Enterprise-grade design
class SegmentedProgressBar extends StatelessWidget {
  /// Training progress (0-50%)
  final double trainingProgress;

  /// Assessment progress (0 or 50%)
  final double assessmentProgress;

  /// Total progress (0-100%)
  double get totalProgress => trainingProgress + assessmentProgress;

  /// Bar height
  final double height;

  /// Primary color (used for training, lighter shade for assessment)
  final Color primaryColor;

  /// Show percentage labels
  final bool showLabels;

  /// Show midpoint divider
  final bool showDivider;

  const SegmentedProgressBar({
    super.key,
    required this.trainingProgress,
    required this.assessmentProgress,
    this.height = 12.0,
    this.primaryColor = const Color(0xFF3F51B5), // Indigo
    this.showLabels = true,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    // Colors
    final trainingColor = primaryColor;
    final assessmentColor = primaryColor.withOpacity(0.65); // Lighter shade
    final backgroundColor = Colors.grey[200]!;
    final dividerColor = Colors.grey[500]!;

    // Clamp values - training is 0-50%, assessment is 0 or 50%
    final clampedTraining = trainingProgress.clamp(0.0, 50.0);
    final clampedAssessment = assessmentProgress.clamp(0.0, 50.0);
    final clampedTotal =
        (clampedTraining + clampedAssessment).clamp(0.0, 100.0);

    // Convert to 0-1 scale for rendering
    final trainingFraction = clampedTraining / 100.0; // 0-0.5

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, // FULL WIDTH
      mainAxisSize: MainAxisSize.min,
      children: [
        // Progress Bar - uses LayoutBuilder to get full available width
        LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth;

            return Container(
              width: maxWidth, // FULL WIDTH
              height: height,
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(height / 2),
              ),
              child: Stack(
                children: [
                  // Training Progress Fill (left portion, 0-50%)
                  if (trainingFraction > 0)
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: maxWidth * trainingFraction,
                      child: Container(
                        decoration: BoxDecoration(
                          color: trainingColor,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(height / 2),
                            bottomLeft: Radius.circular(height / 2),
                            topRight: clampedAssessment > 0
                                ? Radius.zero
                                : Radius.circular(height / 2),
                            bottomRight: clampedAssessment > 0
                                ? Radius.zero
                                : Radius.circular(height / 2),
                          ),
                        ),
                      ),
                    ),

                  // Assessment Progress Fill (right portion, 50-100%)
                  if (clampedAssessment > 0)
                    Positioned(
                      left: maxWidth * 0.5, // Start at midpoint
                      top: 0,
                      bottom: 0,
                      width: maxWidth * (clampedAssessment / 100.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: assessmentColor,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.zero,
                            bottomLeft: Radius.zero,
                            topRight: Radius.circular(height / 2),
                            bottomRight: Radius.circular(height / 2),
                          ),
                        ),
                      ),
                    ),

                  // Midpoint Divider at 50%
                  if (showDivider)
                    Positioned(
                      left: maxWidth * 0.5 - 1, // Center the 2px divider
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 2,
                        height: height,
                        color: dividerColor.withOpacity(0.6),
                      ),
                    ),
                ],
              ),
            );
          },
        ),

        // Labels
        if (showLabels) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Training label
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: trainingColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Training: ${clampedTraining.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              // Total percentage (bold center)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: clampedTotal >= 100
                      ? const Color(0xFF4CAF50).withOpacity(0.1)
                      : primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${clampedTotal.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: clampedTotal >= 100
                        ? const Color(0xFF4CAF50)
                        : primaryColor,
                  ),
                ),
              ),
              // Assessment label
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Assessment: ${clampedAssessment.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: assessmentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }
}
