import 'package:flutter/material.dart';
import 'main_container_screen.dart';
import '../services/auth_service.dart';
import '../models/login_request.dart';
import '../models/auth_exception.dart';
import '../utils/app_design.dart';

/// Login Screen
///
/// This screen allows employees to log in with their email and password.
/// Employees can ONLY login - no signup functionality.
/// All employee accounts are created by admins via web panel.
///
/// Login Requirements:
/// - Email must exist in database (created by admin)
/// - Password must match the password assigned by admin
/// - Backend validates all credentials
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  // Controllers for text fields
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Loading state
  bool _isLoading = false;

  // Error message state
  String? _errorMessage;

  // Authentication service
  final _authService = AuthService();

  @override
  void dispose() {
    // Clean up controllers to prevent memory leaks
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Validates email format
  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your email';
    }
    // Basic email validation
    if (!value.contains('@') || !value.contains('.')) {
      return 'Please enter a valid email';
    }
    return null;
  }

  /// Validates password
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Handles login button tap
  ///
  /// Validates form, sends credentials to backend API,
  /// and navigates to Dashboard ONLY on successful authentication.
  ///
  /// Error handling:
  /// - Email not found: Shows clear error message
  /// - Incorrect password: Shows clear error message
  /// - Network errors: Shows connection error message
  Future<void> _handleLogin() async {
    // Clear any previous error messages
    setState(() {
      _errorMessage = null;
    });

    // Validate form (client-side validation only)
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Create login request
        final loginRequest = LoginRequest(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

        // Call authentication service
        final response = await _authService.login(loginRequest);

        // Check if still mounted before navigating
        if (!mounted) return;

        // Check if login was successful
        if (response.success) {
          // Clear error message
          setState(() {
            _isLoading = false;
            _errorMessage = null;
          });

          // Navigate to Main Container with 4-tab navigation
          // Pass user data to container
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => MainContainerScreen(
                userData: response.userData,
              ),
            ),
          );
        } else {
          // Login failed (shouldn't happen if backend is correct, but handle it)
          setState(() {
            _isLoading = false;
            _errorMessage =
                response.message ?? 'Login failed. Please try again.';
          });
        }
      } on AuthException catch (e) {
        // Handle authentication-specific errors
        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _errorMessage = e.message;
        });
      } catch (e) {
        // Handle unexpected errors
        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _errorMessage = 'An unexpected error occurred. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesign.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // VimpTech Logo
                  Image.asset(
                    'assets/images/vimptech_logo.png',
                    height: 90,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'VimpTech Training',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppDesign.textPrimary,
                      letterSpacing: -0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sign in to continue',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppDesign.textTertiary,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),

                  // Email Field
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      hintText: 'Enter your email',
                      prefixIcon: Icon(Icons.email_outlined, size: 20),
                    ),
                    validator: _validateEmail,
                  ),
                  const SizedBox(height: 16),

                  // Password Field
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      hintText: 'Enter your password',
                      prefixIcon: Icon(Icons.lock_outlined, size: 20),
                    ),
                    validator: _validatePassword,
                  ),
                  const SizedBox(height: 24),

                  // Error Message Display
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppDesign.errorLight,
                        border: Border.all(
                          color: AppDesign.error.withOpacity(0.3),
                        ),
                        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppDesign.error,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: AppDesign.error,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (_errorMessage != null) const SizedBox(height: 16),

                  // Login Button
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
