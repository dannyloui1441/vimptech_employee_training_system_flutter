import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'services/assessment_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Pre-load the assessment question bank before the app starts.
  await AssessmentService().loadJson();
  runApp(const TrainSyncApp());
}

/// Main application widget
/// This is the root of the Flutter app
class TrainSyncApp extends StatelessWidget {
  const TrainSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VimpTech Training App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Primary color: Indigo
        primaryColor: const Color(0xFF3F51B5),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3F51B5),
          secondary: const Color(0xFF26A69A), // Teal accent
          surface: const Color(0xFFF7F9FC), // Light blue-grey background
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F9FC),

        // Card theme with refined styling
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),

        // AppBar theme
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF3F51B5),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),

        // Elevated button theme
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3F51B5),
            foregroundColor: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),

        // Text theme
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: Color(0xFF212121),
          ),
          titleLarge: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF212121),
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            color: Color(0xFF212121),
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            color: Color(0xFF757575),
          ),
        ),

        useMaterial3: true,
      ),
      // Start with Login Screen
      home: const LoginScreen(),
      builder: (context, child) {
        // Constrain width to mobile size when running on web
        final screenWidth = MediaQuery.of(context).size.width;
        final isDesktop = screenWidth > 600;

        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: Size(
              isDesktop ? 375 : screenWidth,
              MediaQuery.of(context).size.height,
            ),
          ),
          child: Center(
            child: Container(
              width: isDesktop ? 375 : double.infinity,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
