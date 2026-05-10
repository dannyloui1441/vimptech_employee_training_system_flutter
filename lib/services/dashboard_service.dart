import '../models/user_profile.dart';

/// Dashboard Service
/// User profile is now passed directly from login response.
/// This service is kept for compatibility but no longer fetches data.
class DashboardService {
  Future<UserProfile> fetchDashboardData(String userId) async {
    throw UnimplementedError(
      'DashboardService.fetchDashboardData is no longer used. '
      'User profile comes from AuthService login response.',
    );
  }
}
