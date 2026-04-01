/// Authentication Exception
/// 
/// Custom exception for authentication-related errors
class AuthException implements Exception {
  final String message;
  final AuthErrorType errorType;

  AuthException({
    required this.message,
    required this.errorType,
  });

  @override
  String toString() => message;
}

/// Types of authentication errors
enum AuthErrorType {
  emailNotFound,      // Email does not exist in database
  incorrectPassword,  // Password is incorrect
  networkError,       // Network/connection error
  serverError,        // Server error (500, etc.)
  unknown,            // Unknown error
}

