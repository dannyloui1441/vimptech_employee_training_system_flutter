/// Login Response Model
/// 
/// Represents the response from the backend login API
class LoginResponse {
  final bool success;
  final String? message;
  final String? token;
  final Map<String, dynamic>? userData;

  LoginResponse({
    required this.success,
    this.message,
    this.token,
    this.userData,
  });

  /// Creates a LoginResponse from JSON
  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      success: json['success'] ?? false,
      message: json['message'],
      token: json['token'],
      userData: json['user'],
    );
  }
}

