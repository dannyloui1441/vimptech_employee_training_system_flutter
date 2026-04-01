import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Central API Service
/// Single source of truth for all HTTP communication with the Next.js backend.
class ApiService {
  // Replace with real Vercel URL when deployed
  static const String baseUrl =
      'https://vimptech-employee-training-system-web-hcq7-kf5knmxy1.vercel.app';
  // Singleton
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // Auth state
  String? _token;
  String? _employeeId;
  String? _subjectId; // first active subject id, stored after login

  // Completer used by waitForAuth() — signals when setAuth() is called
  Completer<void>? _authCompleter;

  void setAuth({
    required String token,
    required String employeeId,
  }) {
    _token = token;
    _employeeId = employeeId;
    // Signal any waiters that auth is now ready
    if (_authCompleter != null && !_authCompleter!.isCompleted) {
      _authCompleter!.complete();
    }
    _authCompleter = null;
  }

  void setSubjectId(String subjectId) {
    _subjectId = subjectId;
  }

  void clearAuth() {
    _token = null;
    _employeeId = null;
    _subjectId = null;
    // Cancel any pending waiters so they don't hang after logout
    if (_authCompleter != null && !_authCompleter!.isCompleted) {
      _authCompleter!.completeError(
        StateError('Auth cleared before it was ready'),
      );
    }
    _authCompleter = null;
  }

  /// Waits until auth is set, then returns.
  ///
  /// Returns immediately if a token is already present.
  /// Throws a [TimeoutException] if auth is not set within [timeout].
  /// This is event-driven — no polling, no arbitrary delays.
  Future<void> waitForAuth({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (_token != null) return; // Already authenticated — fast path
    _authCompleter ??= Completer<void>();
    await _authCompleter!.future.timeout(
      timeout,
      onTimeout: () => throw TimeoutException(
        'waitForAuth() timed out after ${timeout.inSeconds}s — '
        'setAuth() was never called.',
        timeout,
      ),
    );
  }

  String? get employeeId => _employeeId;
  String? get subjectId => _subjectId;
  bool get isAuthenticated => _token != null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  // ─── AUTH ────────────────────────────────────────────────────────

  /// POST /api/auth/login
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 30));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) return data;
    throw ApiException(
      statusCode: response.statusCode,
      error: data['error'] ?? 'unknown_error',
      message: data['message'] ?? 'Login failed',
    );
  }

  // ─── SUBJECTS & MODULES ──────────────────────────────────────────

  /// GET /api/employees/me/subjects
  /// Returns full subject + module + material tree for logged-in employee
  Future<List<Map<String, dynamic>>> fetchMySubjects() async {
    print('FETCH SUBJECTS: token=$_token');
    print('FETCH SUBJECTS: url=$baseUrl/api/employees/me/subjects');
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/employees/me/subjects'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 30));
      print('FETCH SUBJECTS RESPONSE: ${response.statusCode}');
      print('FETCH SUBJECTS BODY: ${response.body}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return List<Map<String, dynamic>>.from(data['subjects'] ?? []);
      }
      throw ApiException(
        statusCode: response.statusCode,
        error: 'fetch_failed',
        message: 'Failed to fetch subjects',
      );
    } catch (e) {
      print('FETCH SUBJECTS ERROR: $e');
      rethrow;
    }
  }

  // ─── ASSESSMENTS ─────────────────────────────────────────────────

  /// POST /api/assessments/start
  /// Returns shuffled questions for a module without correct answers
  Future<Map<String, dynamic>> startAssessment(String moduleId) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/assessments/start'),
          headers: _headers,
          body: jsonEncode({'moduleId': moduleId}),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw ApiException(
      statusCode: response.statusCode,
      error: 'start_failed',
      message: 'Failed to start assessment',
    );
  }

  /// POST /api/assessments/submit
  Future<Map<String, dynamic>> submitAssessment({
    required String moduleId,
    required Map<String, String> answers,
  }) async {
    if (_employeeId == null || _subjectId == null) {
      throw ApiException(
        statusCode: 401,
        error: 'not_authenticated',
        message: 'Employee not logged in',
      );
    }

    final response = await http
        .post(
          Uri.parse('$baseUrl/api/assessments/submit'),
          headers: _headers,
          body: jsonEncode({
            'moduleId': moduleId,
            'employeeId': _employeeId,
            'subjectId': _subjectId,
            'answers': answers,
          }),
        )
        .timeout(const Duration(seconds: 30));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) return data;
    throw ApiException(
      statusCode: response.statusCode,
      error: data['error'] ?? 'submit_failed',
      message: data['message'] ?? 'Failed to submit assessment',
    );
  }
}

// ─── EXCEPTION ───────────────────────────────────────────────────────────────

class ApiException implements Exception {
  final int statusCode;
  final String error;
  final String message;

  ApiException({
    required this.statusCode,
    required this.error,
    required this.message,
  });

  @override
  String toString() => 'ApiException($statusCode): $error — $message';

  bool get isEmailNotFound => error == 'email_not_found';
  bool get isIncorrectPassword => error == 'incorrect_password';
  bool get isNotEmployee => error == 'not_employee';
  bool get isAlreadyPassed => error == 'already_passed';
}
