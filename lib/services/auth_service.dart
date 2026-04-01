import 'dart:async';
import '../models/login_request.dart';
import '../models/login_response.dart';
import '../models/auth_exception.dart';
import 'api_service.dart';

/// Authentication Service
/// Handles employee login via the real backend API.
class AuthService {
  final _api = ApiService();

  Future<LoginResponse> login(LoginRequest request) async {
    try {
      final data = await _api.login(request.email, request.password);

      // Store auth token and employee ID in ApiService singleton
      final token = data['token'] as String;
      final user = data['user'] as Map<String, dynamic>;
      _api.setAuth(
        token: token,
        employeeId: user['id'].toString(),
      );

      print('AUTH SET: token=$token employeeId=${user['id']}');
      print('API isAuthenticated: ${_api.isAuthenticated}');
      print('API token check: ${_api.employeeId}');

      return LoginResponse(
        success: true,
        message: 'Login successful',
        token: token,
        userData: user,
      );
    } on ApiException catch (e) {
      if (e.isEmailNotFound) {
        throw AuthException(
          message:
              'No account found with this email. Contact your administrator.',
          errorType: AuthErrorType.emailNotFound,
        );
      } else if (e.isIncorrectPassword) {
        throw AuthException(
          message: 'Incorrect password. Please try again.',
          errorType: AuthErrorType.incorrectPassword,
        );
      } else if (e.isNotEmployee) {
        throw AuthException(
          message: 'Only employees can log in via the mobile app.',
          errorType: AuthErrorType.unknown,
        );
      } else {
        throw AuthException(
          message: 'Login failed. Please try again.',
          errorType: AuthErrorType.serverError,
        );
      }
    } catch (e) {
      throw AuthException(
        message: 'Network error. Please check your connection.',
        errorType: AuthErrorType.networkError,
      );
    }
  }
}
