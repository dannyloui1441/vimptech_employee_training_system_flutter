import 'package:flutter/material.dart';
import '../models/assessment_question.dart';
import '../services/assessment_service.dart';
import '../services/training_progress_notifier.dart';
import 'assessment_result_screen.dart';

/// Assessment Screen
///
/// Displays one question at a time with MCQ options.
/// Enforces single-session completion with exit warning.
class AssessmentScreen extends StatefulWidget {
  final String moduleId;
  final String moduleTitle;
  final int? moduleNumber;
  final int? scheduledDay;

  const AssessmentScreen({
    super.key,
    required this.moduleId,
    required this.moduleTitle,
    this.moduleNumber,
    this.scheduledDay,
  });

  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  final AssessmentService _assessmentService = AssessmentService();

  late List<AssessmentQuestion> _questions;
  final Map<String, String> _userAnswers = {};
  int _currentQuestionIndex = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() => _isLoading = true);
    try {
      _questions =
          await _assessmentService.fetchQuestionsFromApi(widget.moduleId);
      setState(() => _isLoading = false);
    } catch (e) {
      // Fallback to local JSON if API fails
      _questions = _assessmentService.getQuestionsForModule(widget.moduleId);
      setState(() => _isLoading = false);
    }
  }

  AssessmentQuestion get _currentQuestion => _questions[_currentQuestionIndex];

  bool get _isFirstQuestion => _currentQuestionIndex == 0;
  bool get _isLastQuestion => _currentQuestionIndex == _questions.length - 1;

  String? get _selectedAnswer => _userAnswers[_currentQuestion.id];
  bool get _hasAnsweredCurrent => _selectedAnswer != null;

  void _selectAnswer(String answer) {
    setState(() {
      _userAnswers[_currentQuestion.id] = answer;
    });
  }

  void _goToNextQuestion() {
    if (!_isLastQuestion) {
      setState(() {
        _currentQuestionIndex++;
      });
    }
  }

  void _goToPreviousQuestion() {
    if (!_isFirstQuestion) {
      setState(() {
        _currentQuestionIndex--;
      });
    }
  }

  void _submitAssessment() async {
    final unansweredCount = _questions.length - _userAnswers.length;
    if (unansweredCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Please answer all questions. $unansweredCount remaining.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Try API submission first (server-side grading)
      final result = await _assessmentService.submitToApi(
        moduleId: widget.moduleId,
        userAnswers: _userAnswers,
      );

      if (result.passed) {
        final storedQuestions = _questions
            .map((q) => StoredQuestionData(
                  questionId: q.id,
                  questionText: q.questionText,
                  options: q.options,
                  selectedOption: _userAnswers[q.id] ?? '',
                ))
            .toList();
        TrainingProgressNotifier().markAssessmentPassed(
          widget.moduleId,
          score: result.correctAnswers,
          total: result.totalQuestions,
          percentage: result.percentage,
          questions: storedQuestions,
        );
      }

      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AssessmentResultScreen(
            result: result,
            moduleTitle: widget.moduleTitle,
            moduleNumber: widget.moduleNumber,
            scheduledDay: widget.scheduledDay,
          ),
        ),
      );
    } catch (e) {
      // Fallback to local grading if API submit fails
      if (!mounted) return;
      setState(() => _isLoading = false);
      final result = _assessmentService.calculateResult(
        moduleId: widget.moduleId,
        questions: _questions,
        userAnswers: _userAnswers,
      );

      if (result.passed) {
        final storedQuestions = _questions
            .map((q) => StoredQuestionData(
                  questionId: q.id,
                  questionText: q.questionText,
                  options: q.options,
                  selectedOption: _userAnswers[q.id] ?? '',
                ))
            .toList();
        TrainingProgressNotifier().markAssessmentPassed(
          widget.moduleId,
          score: result.correctAnswers,
          total: result.totalQuestions,
          percentage: result.percentage,
          questions: storedQuestions,
        );
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AssessmentResultScreen(
            result: result,
            moduleTitle: widget.moduleTitle,
            moduleNumber: widget.moduleNumber,
            scheduledDay: widget.scheduledDay,
          ),
        ),
      );
    }
  }

  Future<bool> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange),
              SizedBox(width: 8),
              Text('Exit Assessment?'),
            ],
          ),
          content: const Text(
            'You must complete the assessment in one attempt. '
            'If you exit now, your progress will be lost and you will need to start over.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Continue Assessment'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Exit'),
            ),
          ],
        );
      },
    );
    return shouldExit ?? false;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Loading...'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final allow = await _confirmExit();
        if (allow && mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.moduleNumber != null
                ? 'Module ${widget.moduleNumber} Assessment'
                : 'Assessment',
          ),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Progress indicator
              _buildProgressBar(),

              // Question content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Question number and text
                      _buildQuestionHeader(),
                      const SizedBox(height: 24),

                      // MCQ options
                      _buildOptions(),
                    ],
                  ),
                ),
              ),

              // Navigation buttons
              _buildNavigationButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    final progress = (_currentQuestionIndex + 1) / _questions.length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.blue,
                ),
              ),
              Text(
                '${_userAnswers.length}/${_questions.length} answered',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey[300],
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'Q${_currentQuestionIndex + 1}',
            style: const TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _currentQuestion.questionText,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildOptions() {
    final options = _currentQuestion.options.entries.toList();
    return Column(
      children: options.map((entry) {
        final optionKey = entry.key;
        final optionText = entry.value;
        final isSelected = _selectedAnswer == optionKey;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _selectAnswer(optionKey),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected ? Colors.blue.withOpacity(0.1) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? Colors.blue : Colors.grey[300]!,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  // Option letter circle
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? Colors.blue : Colors.grey[200],
                    ),
                    child: Center(
                      child: Text(
                        optionKey,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : Colors.grey[700],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Option text
                  Expanded(
                    child: Text(
                      optionText,
                      style: TextStyle(
                        fontSize: 15,
                        color: isSelected ? Colors.blue[800] : Colors.black87,
                        fontWeight:
                            isSelected ? FontWeight.w500 : FontWeight.normal,
                      ),
                    ),
                  ),
                  // Selection indicator
                  if (isSelected)
                    const Icon(Icons.check_circle, color: Colors.blue),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Previous button
          if (!_isFirstQuestion)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _goToPreviousQuestion,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),

          if (!_isFirstQuestion) const SizedBox(width: 12),

          // Next / Submit button
          Expanded(
            flex: _isFirstQuestion ? 2 : 1,
            child: ElevatedButton.icon(
              onPressed: _hasAnsweredCurrent
                  ? (_isLastQuestion ? _submitAssessment : _goToNextQuestion)
                  : null,
              icon:
                  Icon(_isLastQuestion ? Icons.done_all : Icons.arrow_forward),
              label: Text(_isLastQuestion ? 'Submit' : 'Next'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isLastQuestion ? Colors.green : Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
