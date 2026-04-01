import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import '../models/assessment_models.dart';
import '../models/assessment_question.dart';
import '../models/assessment_result.dart';
import 'api_service.dart';

/// AssessmentService — singleton assessment engine.
///
/// Responsibilities:
///   • Load and parse [assessment_all_modules.json] once via [loadJson].
///   • [startAttempt] — randomly select 10 questions, shuffle their options,
///     and return a fresh [AssessmentAttempt].
///   • [submitAttempt] — evaluate answers, compute score/percentage,
///     apply the per-module passing rule, update [AssessmentState].
///
/// Rules:
///   • 10 random questions per attempt (shuffled fresh each time).
///   • Pass threshold comes from the JSON field [passingPercentage] (default 70).
///   • Unlimited attempts.
///   • In-memory only — no persistence.
///
/// DO NOT modify any UI or training-progress logic from here.
class AssessmentService {
  // ── Singleton ──────────────────────────────────────────────────────────────
  static final AssessmentService _instance = AssessmentService._internal();
  factory AssessmentService() => _instance;
  AssessmentService._internal();

  // ── State ──────────────────────────────────────────────────────────────────

  /// Per-module states: moduleId → AssessmentState
  final Map<String, AssessmentState> _assessmentStates = {};

  /// Raw parsed JSON — list of module objects from the asset.
  late List<dynamic> _rawModules;

  /// Whether [loadJson] has completed successfully.
  bool _loaded = false;

  final _rng = Random();

  /// Holds an in-progress attempt created by the [getQuestionsForModule] shim
  /// so [calculateResult] can populate userAnswers and finalise via
  /// [submitAttempt], making [getState()] available for the review screen.
  final Map<String, AssessmentAttempt> _pendingAttempts = {};

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Must be called once (e.g. in main()) before any other method.
  /// Idempotent — safe to call again; re-loads only if not yet loaded.
  Future<void> loadJson() async {
    if (_loaded) return;
    final raw =
        await rootBundle.loadString('assets/assessment_all_modules.json');
    _rawModules = jsonDecode(raw) as List<dynamic>;
    _loaded = true;
  }

  /// Returns a new [AssessmentAttempt] for [moduleId].
  ///
  /// Picks 10 random questions from the module's question pool,
  /// shuffles each question's options, and maps option keys so that
  /// [QuestionInstance.correctAnswer] always refers to the correct
  /// key in the shuffled layout.
  ///
  /// Throws [StateError] if [loadJson] was not called first.
  /// Throws [ArgumentError] if [moduleId] is not found in the JSON.
  AssessmentAttempt startAttempt(String moduleId) {
    _assertLoaded();

    final moduleData = _findModule(moduleId);
    final allQuestions =
        List<Map<String, dynamic>>.from(moduleData['questions'] as List);

    // Shuffle the full question pool.
    allQuestions.shuffle(_rng);

    // Pick at most 10.
    final selected = allQuestions.take(10).toList();

    // Build QuestionInstances with shuffled options.
    final questionInstances = selected.map((q) {
      return _buildQuestionInstance(q);
    }).toList();

    // Determine attempt number.
    final state = _stateFor(moduleId);
    final attemptNumber = state.totalAttempts + 1;

    return AssessmentAttempt(
      attemptNumber: attemptNumber,
      attemptedAt: DateTime.now(),
      questions: questionInstances,
    );
  }

  /// Evaluates [attempt.userAnswers] against the correct answers,
  /// updates [AssessmentState] for [moduleId], and returns the
  /// same [attempt] object with [score], [percentage], and [passed] set.
  ///
  /// Passing rule: percentage >= passingPercentage from JSON (default 70).
  AssessmentAttempt submitAttempt(String moduleId, AssessmentAttempt attempt) {
    _assertLoaded();

    final moduleData = _findModule(moduleId);
    final passingPct =
        (moduleData['passingPercentage'] as num?)?.toDouble() ?? 70.0;

    // Score: count correct answers.
    int correct = 0;
    for (final question in attempt.questions) {
      final userAnswer = attempt.userAnswers[question.id];
      if (userAnswer != null && userAnswer == question.correctAnswer) {
        correct++;
      }
    }

    final total = attempt.questions.length;
    final pct = total > 0 ? (correct / total) * 100.0 : 0.0;
    final passed = pct >= passingPct;

    attempt.score = correct;
    attempt.percentage = pct;
    attempt.passed = passed;

    // Update state.
    final state = _stateFor(moduleId);
    state.totalAttempts++;
    state.attempts.add(attempt);
    if (passed) state.hasPassed = true;

    return attempt;
  }

  /// Returns the [AssessmentState] for [moduleId], or null if no attempt
  /// has been made yet.
  AssessmentState? getState(String moduleId) {
    return _assessmentStates[moduleId];
  }

  /// Returns the passing percentage for a given module from the JSON.
  /// Returns 70.0 if the module is not found or has no passingPercentage.
  double getPassingPercentage(String moduleId) {
    if (!_loaded) return 70.0;
    try {
      final moduleData = _findModule(moduleId);
      return (moduleData['passingPercentage'] as num?)?.toDouble() ?? 70.0;
    } catch (_) {
      return 70.0;
    }
  }

  /// Returns true if the JSON has been loaded and contains [moduleId].
  bool hasModule(String moduleId) {
    if (!_loaded) return false;
    try {
      _findModule(moduleId);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  void _assertLoaded() {
    if (!_loaded) {
      throw StateError(
          'AssessmentService.loadJson() must be called before using the service.');
    }
  }

  Map<String, dynamic> _findModule(String moduleId) {
    final result = _rawModules.cast<Map<String, dynamic>>().firstWhere(
          (m) => m['moduleId'] == moduleId,
          orElse: () => throw ArgumentError(
              'Module "$moduleId" not found in assessment JSON.'),
        );
    return result;
  }

  AssessmentState _stateFor(String moduleId) {
    return _assessmentStates.putIfAbsent(
      moduleId,
      () => AssessmentState(moduleId: moduleId),
    );
  }

  /// Builds a [QuestionInstance] from a raw JSON question map.
  ///
  /// Steps:
  ///   1. Convert original options to List<MapEntry<String, String>>.
  ///   2. Shuffle the entry list.
  ///   3. Rebuild a new Map assigning fresh keys A, B, C, D.
  ///   4. Detect which new key holds the original correct-answer value.
  ///   5. Store that new key as [QuestionInstance.correctAnswer].
  QuestionInstance _buildQuestionInstance(Map<String, dynamic> raw) {
    // Step 1 — parse original options and find the correct answer's text value.
    final originalOptions =
        Map<String, String>.from(raw['options'] as Map<String, dynamic>);
    final originalCorrectKey = raw['correctAnswer'] as String;
    final correctValue = originalOptions[originalCorrectKey]!;

    // Step 2 — convert to entries and shuffle.
    final entries = originalOptions.entries.toList();
    entries.shuffle(_rng);

    // Step 3 & 4 — assign new A/B/C/D keys and detect correct key.
    const newKeys = ['A', 'B', 'C', 'D'];
    final shuffledOptions = <String, String>{};
    String newCorrectKey = newKeys[0]; // safe default; overwritten below

    for (var i = 0; i < entries.length && i < newKeys.length; i++) {
      final newKey = newKeys[i];
      final value = entries[i].value;
      shuffledOptions[newKey] = value;
      // Step 4 — match by value text, not by original key.
      if (value == correctValue) {
        newCorrectKey = newKey;
      }
    }

    // Step 5 — store updated correctAnswer (now refers to the shuffled layout).
    return QuestionInstance(
      id: raw['id'] as String,
      question: raw['question'] as String,
      shuffledOptions: shuffledOptions,
      correctAnswer: newCorrectKey,
      explanation: raw['explanation'] as String? ?? '',
    );
  }

  // ── Backward-compat shims (keeps existing assessment_screen.dart compiling) ─
  // These methods bridge the old AssessmentQuestion/AssessmentResult types
  // to the new JSON-backed engine. They will be removed when the UI phase
  // is rebuilt. DO NOT use these in new code.

  /// Shim: returns 10 shuffled [AssessmentQuestion]s for the given module.
  /// Internally calls [startAttempt] so the attempt (with [QuestionInstance]s
  /// and their correct answers) is stored in [AssessmentState] and available
  /// for the review screen via [getState].
  List<AssessmentQuestion> getQuestionsForModule(String moduleId) {
    if (!_loaded) return [];
    try {
      // startAttempt stores questions in AssessmentState for the review screen.
      final attempt = startAttempt(moduleId);
      _pendingAttempts[moduleId] = attempt;
      return attempt.questions.map((qi) {
        return AssessmentQuestion(
          id: qi.id,
          questionText: qi.question,
          options: qi.shuffledOptions,
          correctAnswer: qi.correctAnswer, // shuffled key
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// Shim: scores [userAnswers] against [questions] and returns an
  /// [AssessmentResult]. Also finalises the pending [AssessmentAttempt]
  /// (from [getQuestionsForModule]) via [submitAttempt] so that [getState]
  /// returns complete data for the review screen.
  AssessmentResult calculateResult({
    required String moduleId,
    required List<AssessmentQuestion> questions,
    required Map<String, String> userAnswers,
    double passingPercentage = 75.0,
  }) {
    // Populate and submit the pending attempt so AssessmentState is complete.
    final pending = _pendingAttempts.remove(moduleId);
    if (pending != null) {
      pending.userAnswers.addAll(userAnswers);
      submitAttempt(moduleId, pending); // stores in state, marks hasPassed etc.
    }

    // Return the result using the old AssessmentResult type (scores unchanged).
    final pct = _loaded ? getPassingPercentage(moduleId) : passingPercentage;
    int correct = 0;
    for (final q in questions) {
      if (userAnswers[q.id] != null && q.isCorrect(userAnswers[q.id]!)) {
        correct++;
      }
    }
    return AssessmentResult.evaluate(
      moduleId: moduleId,
      totalQuestions: questions.length,
      correctAnswers: correct,
      passingPercentage: pct,
    );
  }

  // ── API-based methods ──────────────────────────────────────────────────────

  /// Fetches questions from the backend API for a given moduleId.
  /// Returns a list of AssessmentQuestion objects built from API response.
  /// The API returns questions WITHOUT correct answers (stripped server-side).
  /// correctAnswer will be empty string — grading happens server-side on submit.
  Future<List<AssessmentQuestion>> fetchQuestionsFromApi(
      String moduleId) async {
    final api = ApiService();
    final data = await api.startAssessment(moduleId);
    final rawQuestions =
        List<Map<String, dynamic>>.from(data['questions'] ?? []);

    return rawQuestions.map((q) {
      return AssessmentQuestion(
        id: q['id'] as String,
        questionText: q['text'] as String,
        options: {
          'A': q['optionA'] as String,
          'B': q['optionB'] as String,
          'C': q['optionC'] as String,
          'D': q['optionD'] as String,
        },
        correctAnswer: '', // not sent by server — grading is server-side
      );
    }).toList();
  }

  /// Submits answers to the backend and returns the graded result.
  /// Used when questions were fetched from API (correct answers not in client).
  Future<AssessmentResult> submitToApi({
    required String moduleId,
    required Map<String, String> userAnswers,
  }) async {
    final api = ApiService();
    final data = await api.submitAssessment(
      moduleId: moduleId,
      answers: userAnswers,
    );

    final score = data['score'] as int;
    final passed = data['passed'] as bool;
    final passingScore = data['passingScore'] as int? ?? 70;
    final totalAnswered = userAnswers.length;

    return AssessmentResult(
      moduleId: moduleId,
      totalQuestions: totalAnswered,
      correctAnswers: (score * totalAnswered / 100).round(),
      percentage: score.toDouble(),
      passed: passed,
    );
  }
}
