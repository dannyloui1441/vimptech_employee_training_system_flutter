import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/subject_service.dart';
import '../services/training_progress_notifier.dart';
import '../models/training_module.dart';
import '../utils/app_design.dart';
import 'login_screen.dart';

/// Profile Screen
///
/// Displays employee profile info, training summary, and logout.
/// All data is backend-driven via ApiService + SubjectService.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    print('PROFILE OPENED');

    final api = ApiService();
    final userData = api.userData;
    final employeeName = userData?['name']?.toString() ?? 'Employee';
    final employeeEmail = userData?['email']?.toString() ?? '';
    final employeeDept = userData?['department']?.toString() ?? '';
    final employeeRole = userData?['role']?.toString() ?? 'Employee';
    final employeeId = api.employeeId ?? '';

    final modules = SubjectService().modules;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: AppDesign.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      backgroundColor: AppDesign.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          children: [
            // ── Profile Header Card ─────────────────────────────────────
            _buildProfileHeader(
              name: employeeName,
              email: employeeEmail,
              department: employeeDept,
              role: employeeRole,
              employeeId: employeeId,
            ),
            const SizedBox(height: 18),

            // ── Training Summary Card ───────────────────────────────────
            _buildTrainingSummary(modules),
            const SizedBox(height: 18),

            // ── Account Section ─────────────────────────────────────────
            _buildAccountSection(context),
          ],
        ),
      ),
    );
  }

  // ── PART 3 — Profile Header ─────────────────────────────────────────────

  Widget _buildProfileHeader({
    required String name,
    required String email,
    required String department,
    required String role,
    required String employeeId,
  }) {
    return Container(
      decoration: AppDesign.cardDecorationElevated,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Avatar
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppDesign.primary.withOpacity(0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 42,
                backgroundColor: AppDesign.accent,
                child: Text(
                  _getInitials(name),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppDesign.primary,
                    letterSpacing: 1,
                    shadows: [
                      Shadow(color: Colors.black12, offset: Offset(0, 0.5), blurRadius: 1),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Name
            Text(
              name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppDesign.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),

            // Role badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: AppDesign.statusBadge(AppDesign.accent),
              child: Text(
                role,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppDesign.textPrimary,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Divider
            Container(
              height: 1,
              color: AppDesign.divider,
            ),
            const SizedBox(height: 16),

            // Info rows
            if (email.isNotEmpty)
              _buildInfoRow(Icons.email_outlined, 'Email', email),
            if (department.isNotEmpty)
              _buildInfoRow(Icons.business_outlined, 'Department', department),
            if (employeeId.isNotEmpty)
              _buildInfoRow(Icons.badge_outlined, 'Employee ID', employeeId),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppDesign.surface,
              borderRadius: BorderRadius.circular(AppDesign.radiusSm),
            ),
            child: Icon(icon, size: 16, color: AppDesign.textTertiary),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppDesign.textTertiary,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppDesign.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  // ── PART 4 — Training Summary ───────────────────────────────────────────

  Widget _buildTrainingSummary(List<TrainingModule> modules) {
    final total = modules.length;
    final completed =
        modules.where((m) => m.overallProgress >= 100).length;
    final overallPercent = total > 0
        ? (modules.fold<int>(0, (sum, m) => sum + m.overallProgress) / total)
            .round()
        : 0;

    return Container(
      decoration: AppDesign.cardDecoration,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: AppDesign.iconContainer(AppDesign.accent),
                  child: const Icon(Icons.school_outlined,
                      size: 18, color: AppDesign.accent),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Training Summary',
                  style: AppDesign.sectionTitle,
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesign.radiusXs),
              child: LinearProgressIndicator(
                value: overallPercent / 100.0,
                backgroundColor: AppDesign.surfaceAlt,
                valueColor: const AlwaysStoppedAnimation<Color>(
                    AppDesign.accent),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 18),

            // Stats row
            Row(
              children: [
                _buildStatItem(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Completed',
                  value: '$completed / $total',
                  color: AppDesign.success,
                ),
                const SizedBox(width: 20),
                _buildStatItem(
                  icon: Icons.trending_up_rounded,
                  label: 'Overall Progress',
                  value: '$overallPercent%',
                  color: AppDesign.accent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: AppDesign.iconContainer(color),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppDesign.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppDesign.textTertiary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── PART 5 + 6 + 7 — Account Section with Logout ───────────────────────

  Widget _buildAccountSection(BuildContext context) {
    return Container(
      decoration: AppDesign.cardDecoration,
      child: Column(
        children: [
          // Section header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: AppDesign.iconContainer(AppDesign.primary),
                  child: const Icon(Icons.settings_outlined,
                      size: 18, color: AppDesign.primary),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Account',
                  style: AppDesign.sectionTitle,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // App version
          _buildAccountTile(
            icon: Icons.info_outline_rounded,
            title: 'App Version',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppDesign.surface,
                borderRadius: BorderRadius.circular(AppDesign.radiusFull),
              ),
              child: const Text(
                '1.0.0',
                style: TextStyle(
                  fontSize: 12,
                  color: AppDesign.textTertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          // Placeholder
          _buildAccountTile(
            icon: Icons.tune_outlined,
            title: 'More Settings',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppDesign.surfaceAlt,
                borderRadius: BorderRadius.circular(AppDesign.radiusFull),
              ),
              child: const Text(
                'Coming Soon',
                style: TextStyle(
                  fontSize: 11,
                  color: AppDesign.textTertiary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 1,
              color: AppDesign.divider,
            ),
          ),

          // Logout button
          _buildAccountTile(
            icon: Icons.logout_rounded,
            title: 'Logout',
            iconColor: AppDesign.error,
            titleColor: AppDesign.error,
            onTap: () => _showLogoutDialog(context),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildAccountTile({
    required IconData icon,
    required String title,
    Widget? trailing,
    Color? iconColor,
    Color? titleColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: iconColor ?? AppDesign.textTertiary,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: titleColor ?? AppDesign.textPrimary,
                ),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  // ── PART 7 — Logout Confirmation Dialog ─────────────────────────────────

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesign.radiusXl),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: AppDesign.iconContainer(AppDesign.error),
              child: const Icon(Icons.logout_rounded,
                  color: AppDesign.error, size: 18),
            ),
            const SizedBox(width: 12),
            const Text(
              'Logout',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppDesign.textPrimary,
              ),
            ),
          ],
        ),
        content: const Text(
          'Are you sure you want to logout?',
          style: TextStyle(
            fontSize: 15,
            height: 1.4,
            color: AppDesign.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: AppDesign.textTertiary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop(); // Close dialog
              _performLogout(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDesign.error,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDesign.radiusSm),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: const Text(
              'Logout',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ── PART 6 + 8 + 9 — Full Logout Implementation ────────────────────────

  void _performLogout(BuildContext context) {
    // 1. Clear auth state (token, employeeId, userData from memory + storage)
    ApiService().clearAuth();

    // 2. Clear cached subjects/modules
    SubjectService().clear();

    // 3. Clear notifier in-session cache
    // TrainingProgressNotifier is a singleton — no dispose needed, just no data
    TrainingProgressNotifier().refresh();

    print('LOGOUT SUCCESS');

    // 4. Navigate to LoginScreen and remove ALL previous routes
    //    This prevents back-navigation into protected screens (PART 9)
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}
