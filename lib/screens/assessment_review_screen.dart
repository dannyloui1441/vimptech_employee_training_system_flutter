import 'package:flutter/material.dart';
import '../models/assessment_models.dart';
import '../services/assessment_service.dart';
import '../services/training_progress_notifier.dart';

/// Assessment Review Screen
///
/// Read-only review of a completed assessment.
/// Correct/incorrect state is derived directly from the stored
/// [AssessmentAttempt] in [AssessmentService], which guarantees that
/// the same shuffled correctAnswer used during scoring is used for display.
class AssessmentReviewScreen extends StatelessWidget {
  final String moduleId;
  final String moduleTitle;
  final StoredAssessmentResult result;

  const AssessmentReviewScreen({
    super.key,
    required this.moduleId,
    required this.moduleTitle,
    required this.result,
  });

  /// The last stored attempt for this module — contains [QuestionInstance]s
  /// (with correct shuffled answer keys) and [userAnswers].
  AssessmentAttempt? get _lastAttempt =>
      AssessmentService().getState(moduleId)?.attempts.lastOrNull;

  /// Lookup: questionId → QuestionInstance (for correctAnswer + explanation).
  Map<String, QuestionInstance> _instanceMap(AssessmentAttempt attempt) => {
        for (final q in attempt.questions) q.id: q,
      };

  @override
  Widget build(BuildContext context) {
    final attempt = _lastAttempt;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text('$moduleTitle Review'),
        backgroundColor: const Color(0xFF3F51B5),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildSummaryHeader(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: result.questions.length,
              itemBuilder: (context, index) {
                final storedQ = result.questions[index];

                // ── Attempt-based comparison (Step 1 of fix) ─────────────
                // Use userAnswers from the stored attempt, and correctAnswer
                // from the matching QuestionInstance. Both are guaranteed to
                // reference the same shuffled key space.
                final String? userAnswer =
                    attempt?.userAnswers[storedQ.questionId];
                final QuestionInstance? instance = attempt != null
                    ? _instanceMap(attempt)[storedQ.questionId]
                    : null;
                final String? correctAnswer = instance?.correctAnswer;
                final bool isUserCorrect = userAnswer != null &&
                    correctAnswer != null &&
                    userAnswer == correctAnswer;

                return _buildQuestionCard(
                  context,
                  index: index,
                  storedQ: storedQ,
                  userAnswer: userAnswer,
                  correctAnswer: correctAnswer,
                  isUserCorrect: isUserCorrect,
                  explanation: instance?.explanation ?? '',
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Summary header ──────────────────────────────────────────────────────────

  Widget _buildSummaryHeader() {
    final passed = result.percentage >= 70;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF3F51B5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3F51B5).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatPill(
              '${result.score}/${result.total}', 'Score', Icons.quiz_outlined),
          Container(width: 1, height: 40, color: Colors.white24),
          _buildStatPill('${result.percentage.toStringAsFixed(1)}%',
              'Percentage', Icons.percent),
          Container(width: 1, height: 40, color: Colors.white24),
          _buildStatPill(
            passed ? 'Passed' : 'Failed',
            'Result',
            passed ? Icons.emoji_events_outlined : Icons.close,
            valueColor:
                passed ? const Color(0xFF69F0AE) : const Color(0xFFFF7043),
          ),
        ],
      ),
    );
  }

  Widget _buildStatPill(String value, String label, IconData icon,
      {Color valueColor = Colors.white}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: valueColor, size: 20),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                color: valueColor, fontSize: 17, fontWeight: FontWeight.bold)),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  // ── Question card ───────────────────────────────────────────────────────────

  Widget _buildQuestionCard(
    BuildContext context, {
    required int index,
    required StoredQuestionData storedQ,
    required String? userAnswer,
    required String? correctAnswer,
    required bool isUserCorrect,
    required String explanation,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 1,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── STEP 1 — Result header ──────────────────────────────────
            _buildResultHeader(index, isUserCorrect),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Question text
                  Text(
                    storedQ.questionText,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ── STEP 2 — Colour-coded options ───────────────────────
                  ...storedQ.options.entries.map((entry) {
                    final String optionKey = entry.key;
                    final String optionText = entry.value;

                    // Exact comparison variables as specified:
                    final bool isCorrectOption =
                        correctAnswer != null && optionKey == correctAnswer;
                    final bool isUserSelected =
                        userAnswer != null && optionKey == userAnswer;

                    return _buildOptionRow(
                      optionKey: optionKey,
                      optionText: optionText,
                      isCorrectOption: isCorrectOption,
                      isUserSelectedAndWrong:
                          isUserSelected && !isCorrectOption,
                    );
                  }),
                ],
              ),
            ),

            // ── STEP 3 — Collapsible explanation ─────────────────────────
            if (explanation.isNotEmpty) _buildExplanationTile(explanation),

            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // ── Result header (Step 1) ──────────────────────────────────────────────────

  Widget _buildResultHeader(int index, bool isUserCorrect) {
    final bgColor =
        isUserCorrect ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE);
    final iconColor =
        isUserCorrect ? const Color(0xFF2E7D32) : const Color(0xFFC62828);
    final icon = isUserCorrect ? Icons.check_circle : Icons.cancel;
    final label = isUserCorrect ? 'Correct' : 'Incorrect';

    return Container(
      width: double.infinity,
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Q${index + 1}',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold, color: iconColor),
            ),
          ),
          const Spacer(),
          Text(label,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold, color: iconColor)),
          const SizedBox(width: 6),
          Icon(icon, color: iconColor, size: 20),
        ],
      ),
    );
  }

  // ── Option row (Step 2) ─────────────────────────────────────────────────────

  Widget _buildOptionRow({
    required String optionKey,
    required String optionText,
    required bool isCorrectOption,
    required bool isUserSelectedAndWrong,
  }) {
    // Styling rules (exactly as specified):
    // 1. isCorrectOption           → green
    // 2. isUserSelectedAndWrong   → red
    // 3. else                      → neutral grey
    final Color bgColor;
    final Color borderColor;
    final Color keyCircleColor;
    final Color textColor;
    final Widget? trailingIcon;

    if (isCorrectOption) {
      bgColor = const Color(0xFFE8F5E9);
      borderColor = const Color(0xFF43A047);
      keyCircleColor = const Color(0xFF43A047);
      textColor = const Color(0xFF1B5E20);
      trailingIcon =
          const Icon(Icons.check_circle, color: Color(0xFF43A047), size: 18);
    } else if (isUserSelectedAndWrong) {
      bgColor = const Color(0xFFFFEBEE);
      borderColor = const Color(0xFFE53935);
      keyCircleColor = const Color(0xFFE53935);
      textColor = const Color(0xFFB71C1C);
      trailingIcon =
          const Icon(Icons.cancel, color: Color(0xFFE53935), size: 18);
    } else {
      bgColor = const Color(0xFFF5F5F5);
      borderColor = Colors.transparent;
      keyCircleColor = const Color(0xFFBDBDBD);
      textColor = const Color(0xFF616161);
      trailingIcon = null;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: keyCircleColor),
            child: Center(
              child: Text(
                optionKey,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              optionText,
              style: TextStyle(
                color: textColor,
                fontWeight: (isCorrectOption || isUserSelectedAndWrong)
                    ? FontWeight.bold
                    : FontWeight.normal,
                fontSize: 14,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 6),
            trailingIcon,
          ],
        ],
      ),
    );
  }

  // ── Explanation ExpansionTile (Step 3) ──────────────────────────────────────

  Widget _buildExplanationTile(String explanation) {
    return Theme(
      data: ThemeData().copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        childrenPadding: EdgeInsets.zero,
        initiallyExpanded: false,
        leading: const Icon(Icons.lightbulb_outline,
            color: Color(0xFFFFA726), size: 20),
        title: const Text(
          'View Explanation',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFFFFA726)),
        ),
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFDE7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFE082), width: 1),
            ),
            child: Text(
              explanation,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF4E342E), height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
