import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/main_container_screen.dart';
import 'services/assessment_service.dart';
import 'services/api_service.dart';
import 'utils/app_design.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService().init();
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
        // Deep navy primary — refined corporate feel
        primaryColor: AppDesign.primary,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppDesign.primary,
          primary: AppDesign.primary,
          secondary: AppDesign.accent, // Gold for highlights
          surface: AppDesign.surface,
        ),
        scaffoldBackgroundColor: AppDesign.surface,

        // Card theme — subtle border + shadow, consistent radius
        cardTheme: CardThemeData(
          color: AppDesign.cardBg,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesign.radiusLg),
            side: BorderSide(
              color: AppDesign.border.withOpacity(0.5),
              width: 0.5,
            ),
          ),
          margin: EdgeInsets.zero,
        ),

        // AppBar — deep navy, clean
        appBarTheme: const AppBarTheme(
          backgroundColor: AppDesign.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          shape: Border(
            bottom: BorderSide(color: AppDesign.accent, width: 1.5),
          ),
          titleTextStyle: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: -0.3,
          ),
        ),

        // Elevated button — Branding Gold with Black text for strong contrast
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppDesign.accent,
            foregroundColor: AppDesign.primary,
            elevation: 0,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              shadows: [
                Shadow(color: Colors.black12, offset: Offset(0, 0.5), blurRadius: 1),
              ],
            ),
          ),
        ),

        // Outlined button
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppDesign.primary,
            side: BorderSide(color: AppDesign.primary.withOpacity(0.3), width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
        ),

        // Input fields — consistent styling
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            borderSide: BorderSide(color: AppDesign.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            borderSide: BorderSide(color: AppDesign.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            borderSide: const BorderSide(color: AppDesign.accent, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            borderSide: const BorderSide(color: AppDesign.error),
          ),
          labelStyle: const TextStyle(
            fontSize: 14,
            color: AppDesign.textSecondary,
          ),
          hintStyle: TextStyle(
            fontSize: 14,
            color: AppDesign.textTertiary,
          ),
        ),

        // Divider
        dividerTheme: const DividerThemeData(
          color: AppDesign.divider,
          thickness: 1,
          space: 0,
        ),

        // Progress Indicator — Gold branding
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: AppDesign.accent,
          linearTrackColor: AppDesign.primarySoft,
          circularTrackColor: AppDesign.primarySoft,
        ),

        // Snackbar
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppDesign.primary,
          contentTextStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesign.radiusMd),
          ),
          elevation: 2,
        ),

        // TabBar Theme — Gold indicator
        tabBarTheme: const TabBarThemeData(
          indicatorColor: AppDesign.accent,
          labelColor: AppDesign.primary,
          unselectedLabelColor: AppDesign.textSecondary,
          labelStyle: TextStyle(
            fontWeight: FontWeight.w700,
          ),
          indicatorSize: TabBarIndicatorSize.label,
        ),

        // Text theme — tighter, more modern
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppDesign.textPrimary,
            letterSpacing: -0.5,
          ),
          titleLarge: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppDesign.textPrimary,
            letterSpacing: -0.3,
          ),
          titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppDesign.textPrimary,
            letterSpacing: -0.2,
          ),
          bodyLarge: TextStyle(
            fontSize: 15,
            color: AppDesign.textPrimary,
            height: 1.55,
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            color: AppDesign.textPrimary,
            height: 1.5,
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            color: AppDesign.textSecondary,
            height: 1.4,
          ),
          labelMedium: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppDesign.textSecondary,
            letterSpacing: 0.2,
          ),
        ),

        useMaterial3: true,
      ),
      // Start with Login Screen or Dashboard if authenticated
      home: ApiService().isAuthenticated
          ? const MainContainerScreen()
          : const LoginScreen(),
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
            child: SizedBox(
              width: isDesktop ? 375 : double.infinity,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
