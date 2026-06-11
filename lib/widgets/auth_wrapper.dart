import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/hod/hod_home_screen.dart';
import '../screens/super_admin/super_admin_home_screen.dart';
import '../screens/teacher/teacher_home_screen.dart';
import 'offline_banner.dart';

/// Root widget that listens to [AuthProvider] and routes the user
/// to the correct screen based on their authentication status and role.
///
/// Flow:
///   AuthStatus.initial    → Splash/loading screen
///   AuthStatus.loading    → Loading indicator
///   AuthStatus.unauthenticated / error → LoginScreen
///   AuthStatus.authenticated → Switch on role:
///       UserRole.superAdmin → SuperAdminHomeScreen (+ offline banner)
///       UserRole.hod        → HODHomeScreen (+ offline banner)
///       UserRole.teacher    → TeacherHomeScreen (+ offline banner)
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        // ─── Determine which screen to show ────────────────

        switch (authProvider.status) {
          case AuthStatus.initial:
            // App is initialising — show splash screen
            return _buildSplashScreen();

          case AuthStatus.loading:
            // Sign-in in progress — show loading
            return _buildLoadingScreen();

          case AuthStatus.authenticated:
            // User is logged in — route based on role, wrapped with banner
            return _routeByRole(authProvider.userModel);

          case AuthStatus.unauthenticated:
          case AuthStatus.error:
            // Not logged in or error — show login (no banner needed)
            return const LoginScreen();
        }
      },
    );
  }

  /// Routes to the correct home screen based on user role.
  /// Each authenticated screen is wrapped in [OfflineBannerWrapper].
  Widget _routeByRole(UserModel? user) {
    if (user == null) return const LoginScreen();

    switch (user.role) {
      case UserRole.superAdmin:
        return const OfflineBannerWrapper(child: SuperAdminHomeScreen());

      case UserRole.hod:
        return const OfflineBannerWrapper(child: HODHomeScreen());

      case UserRole.teacher:
        return const OfflineBannerWrapper(child: TeacherHomeScreen());
    }
  }

  /// Splash screen shown while Firebase Auth initialises.
  Widget _buildSplashScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D1B2A), Color(0xFF1B2D45)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  size: 44,
                  color: Color(0xFF64B5F6),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'SAAPMS',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 32),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Color(0xFF64B5F6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Loading screen during sign-in.
  Widget _buildLoadingScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D1B2A), Color(0xFF1B2D45)],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Color(0xFF64B5F6),
                ),
              ),
              SizedBox(height: 20),
              Text(
                'Signing in...',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
