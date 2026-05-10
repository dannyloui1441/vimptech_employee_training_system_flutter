import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Central API Service
/// Single source of truth for all HTTP communication with the Next.js backend.
class ApiService {
  // Base URL of the deployed Next.js backend.
  // String.fromEnvironment expects a dart-define key, not a URL — use a
  // plain constant here for the mobile app. Override at build time via
  //   --dart-define=BASE_URL=https://...
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue:
        'https://vimptech-employee-training-system-web-hcq7-m1114ijt0.vercel.app',
  );
  // Singleton
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // Auth state
  String? _token;
  String? _employeeId;
  String? _subjectId; // first active subject id, stored after login

  // User profile data (persisted for profile screen)
  Map<String, dynamic>? _userData;

  // Completer used by waitForAuth() — signals when setAuth() is called
  Completer<void>? _authCompleter;

  void setAuth({
    required String token,
    required String employeeId,
  }) {
    _token = token;
    _employeeId = employeeId;

    // Asynchronously save to persistent storage
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString('auth_token', token);
      prefs.setString('employee_id', employeeId);
    });

    // Signal any waiters that auth is now ready
    if (_authCompleter != null && !_authCompleter!.isCompleted) {
      _authCompleter!.complete();
    }
    _authCompleter = null;
  }

  /// Persists user profile data for the profile screen.
  /// Called after successful login.
  void setUserData(Map<String, dynamic> userData) {
    _userData = userData;
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString('user_name', userData['name']?.toString() ?? '');
      prefs.setString('user_email', userData['email']?.toString() ?? '');
      prefs.setString('user_department', userData['department']?.toString() ?? '');
      prefs.setString('user_role', userData['role']?.toString() ?? 'Employee');
    });
  }

  /// Returns cached user profile data.
  Map<String, dynamic>? get userData => _userData;

  void setSubjectId(String subjectId) {
    _subjectId = subjectId;
  }

  void clearAuth() {
    _token = null;
    _employeeId = null;
    _subjectId = null;
    _userData = null;

    // Clear ALL persisted data securely on logout
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove('auth_token');
      prefs.remove('employee_id');
      prefs.remove('user_name');
      prefs.remove('user_email');
      prefs.remove('user_department');
      prefs.remove('user_role');
    });

    // Cancel any pending waiters so they don't hang after logout
    if (_authCompleter != null && !_authCompleter!.isCompleted) {
      _authCompleter!.completeError(
        StateError('Auth cleared before it was ready'),
      );
    }
    _authCompleter = null;
  }

  /// Loads persisted auth state on app startup.
  /// Supports both JWT tokens and legacy emp_<id> tokens.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final employeeId = prefs.getString('employee_id');

    if (token != null) {
      // Accept both JWT (xxx.yyy.zzz) and legacy emp_<id> tokens.
      // Both are valid for the mobile employee app.
      final isJwt = token.contains('.') && token.split('.').length == 3;
      final isLegacyEmp = token.startsWith('emp_');

      if (!isJwt && !isLegacyEmp) {
        print('INIT: Unrecognised token format, clearing storage: $token');
        prefs.remove('auth_token');
        prefs.remove('employee_id');
        return;
      }

      _token = token;
      _employeeId = employeeId;

      // Restore user profile data from persistent storage
      _userData = {
        'id': employeeId,
        'name': prefs.getString('user_name') ?? '',
        'email': prefs.getString('user_email') ?? '',
        'department': prefs.getString('user_department') ?? '',
        'role': prefs.getString('user_role') ?? 'Employee',
      };

      print(
          'INIT: Restored session — token=${token.substring(0, token.length.clamp(0, 20))}… employeeId=$employeeId');
    } else {
      print('INIT: No stored token found, user must log in.');
    }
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

  // ─── PROGRESS ──────────────────────────────────────────────────────────

  /// POST /api/modules/progress
  /// Sends the module content progress to the backend.
  Future<void> updateModuleProgress({
    required String moduleId,
    required String subjectId,
    required int progress,
  }) async {
    // ── STRICT DEBUG ────────────────────────────────────────────────
    print('CALLING PROGRESS API');
    print('TOKEN: $_token');
    print('SUBJECT ID: $subjectId');
    final url = '$baseUrl/api/modules/progress';
    final body = {
      'moduleId': moduleId,
      'subjectId': subjectId,
      'progress': progress,
    };
    print('URL: $url');
    print('REQUEST BODY: ${jsonEncode(body)}');
    // ────────────────────────────────────────────────────────────────

    if (_token == null) {
      print('api_service: token is null, cannot update module progress');
      return;
    }

    try {
      final response = await http
          .post(
            Uri.parse(url),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      // ── STRICT DEBUG ──────────────────────────────────────────────
      print('RESPONSE STATUS: ${response.statusCode}');
      print('RESPONSE BODY: ${response.body}');
      // ──────────────────────────────────────────────────────────────

      if (response.statusCode != 200) {
        print(
            'updateModuleProgress failed: ${response.statusCode} - ${response.body}');
      } else {
        print('MODULE PROGRESS SENT: $progress% '
            '(moduleId=$moduleId, subjectId=$subjectId)');
      }
    } catch (e) {
      print('updateModuleProgress error: $e');
    }
  }

  // ─── SUBJECTS & MODULES ──────────────────────────────────────────

  /// GET /api/employees/me/subjects
  /// Returns full subject + module + material tree for logged-in employee
  Future<List<Map<String, dynamic>>> fetchMySubjects() async {
    if (_token == null) {
      throw Exception('Token is null before fetching subjects');
    }
    print('TOKEN USED: $_token');
    print('FETCH SUBJECTS: url=$baseUrl/api/employees/me/subjects');
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/employees/me/subjects'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 30));
      print('FETCH SUBJECTS RESPONSE: ${response.statusCode}');
      print('RAW API RESPONSE: ${response.body}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final subjects =
            List<Map<String, dynamic>>.from(data['subjects'] ?? []);
        print('FETCH SUBJECTS: parsed ${subjects.length} subject(s)');
        return subjects;
      }
      throw ApiException(
        statusCode: response.statusCode,
        error: 'fetch_failed',
        message: 'Failed to fetch subjects (HTTP ${response.statusCode})',
      );
    } catch (e, stack) {
      print('FETCH SUBJECTS ERROR: $e');
      print('FETCH SUBJECTS STACK: $stack');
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
    // JWT carries employee identity — only require an active token
    if (_token == null) {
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

  // ─── ASSESSMENT REVIEW ──────────────────────────────────────────────────

  /// POST /api/assessments/review
  /// Fetches the graded review data for a completed assessment from the backend.
  /// Returns questions with selectedAnswer, correctAnswer, score, total.
  Future<Map<String, dynamic>> fetchAssessmentReview(String moduleId) async {
    if (_token == null) {
      throw ApiException(
        statusCode: 401,
        error: 'not_authenticated',
        message: 'Employee not logged in',
      );
    }

    final response = await http
        .post(
          Uri.parse('$baseUrl/api/assessments/review'),
          headers: _headers,
          body: jsonEncode({'moduleId': moduleId}),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    throw ApiException(
      statusCode: response.statusCode,
      error: data['error']?.toString() ?? 'review_failed',
      message:
          data['message']?.toString() ?? 'Failed to fetch assessment review',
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
