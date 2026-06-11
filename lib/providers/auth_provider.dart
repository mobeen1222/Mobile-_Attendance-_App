import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

/// Authentication states for the app.
enum AuthStatus {
  initial, // App just launched, checking auth state
  authenticated, // User is logged in and profile is loaded
  unauthenticated, // No user logged in
  loading, // Sign-in/register in progress
  error, // An error occurred
}

/// Provider that manages authentication state for the entire app.
///
/// Listens to Firebase Auth state changes and fetches user role
/// from Firestore to determine which home screen to show.
///
/// Offline Behaviour:
///   When the device is offline and a Firebase user token exists, the provider
///   falls back to the locally cached [UserModel] so the app can still
///   route the user to the correct home screen without a network round-trip.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  // ─── State ───────────────────────────────────────────────

  AuthStatus _status = AuthStatus.initial;
  UserModel? _userModel;
  String? _errorMessage;
  bool _isOffline = false;
  StreamSubscription<User?>? _authSubscription;

  // ─── Getters ─────────────────────────────────────────────

  AuthStatus get status => _status;
  UserModel? get userModel => _userModel;
  String? get errorMessage => _errorMessage;

  /// True when the last profile fetch was served from the local cache
  /// because the network was unavailable.
  bool get isOffline => _isOffline;

  /// Quick access to the current user's role.
  UserRole? get userRole => _userModel?.role;

  /// Whether the user is fully authenticated with a loaded profile.
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _status == AuthStatus.loading;

  /// Role-specific convenience getters.
  bool get isSuperAdmin => _userModel?.isSuperAdmin ?? false;
  bool get isHOD => _userModel?.isHOD ?? false;
  bool get isTeacher => _userModel?.isTeacher ?? false;

  // ─── Initialisation ─────────────────────────────────────

  AuthProvider() {
    _initAuthListener();
  }

  /// Listen to Firebase Auth state changes.
  /// When a user logs in/out, this fires automatically.
  ///
  /// On network error, falls back to the cached [UserModel] via [AuthService].
  void _initAuthListener() {
    _authSubscription = _authService.authStateChanges.listen(
      (User? firebaseUser) async {
        if (firebaseUser != null) {
          // User is logged in — fetch their profile from Firestore
          try {
            _userModel = await _authService.getCurrentUserProfile();
            if (_userModel != null) {
              _status = AuthStatus.authenticated;
              _isOffline = false;
            } else {
              _status = AuthStatus.unauthenticated;
              _errorMessage = 'User profile not found.';
            }
          } on FirebaseException catch (e) {
            // Network error but token is valid → use cached profile
            if (_isNetworkError(e.code)) {
              final cached = await _authService.getCurrentUserProfile();
              if (cached != null) {
                _userModel = cached;
                _status = AuthStatus.authenticated;
                _isOffline = true;
                debugPrint('📦 AuthProvider: Using cached profile (offline)');
              } else {
                _status = AuthStatus.error;
                _errorMessage =
                    'You are offline and no cached session was found. '
                    'Please connect to the internet and sign in.';
              }
            } else {
              _status = AuthStatus.error;
              _errorMessage = e.message ?? e.toString();
            }
          } catch (e) {
            _status = AuthStatus.error;
            _errorMessage = e.toString();
          }
        } else {
          // User is logged out
          _userModel = null;
          _status = AuthStatus.unauthenticated;
          _isOffline = false;
        }
        notifyListeners();
      },
    );
  }

  // ─── Sign In ─────────────────────────────────────────────

  /// Sign in with email and password.
  /// On success, the auth state listener will fire and update the UI.
  Future<bool> signIn({required String email, required String password}) async {
    try {
      _status = AuthStatus.loading;
      _errorMessage = null;
      notifyListeners();

      _userModel = await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      _status = AuthStatus.authenticated;
      _isOffline = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _status = AuthStatus.error;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _status = AuthStatus.error;
      _errorMessage = 'An unexpected error occurred.';
      notifyListeners();
      return false;
    }
  }

  // ─── Register (HOD use) ─────────────────────────────────

  /// Register a new user. Called by HOD from the admin panel.
  Future<UserModel?> registerUser({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required String departmentId,
    String? phone,
  }) async {
    try {
      _errorMessage = null;

      final newUser = await _authService.registerUser(
        name: name,
        email: email,
        password: password,
        role: role,
        departmentId: departmentId,
        phone: phone,
      );

      return newUser;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }

  /// Whether any super admin user exists yet.
  Future<bool> hasSuperAdmin() {
    return _authService.hasSuperAdmin();
  }

  /// Create the initial super admin account.
  Future<bool> createSuperAdmin({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      _status = AuthStatus.loading;
      _errorMessage = null;
      notifyListeners();

      final newUser = await _authService.registerUser(
        name: name,
        email: email,
        password: password,
        role: UserRole.superAdmin,
        departmentId: '',
        phone: phone,
      );

      _userModel = newUser;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _status = AuthStatus.error;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _status = AuthStatus.error;
      _errorMessage = 'Failed to create super admin account.';
      notifyListeners();
      return false;
    }
  }

  // ─── Sign Out ────────────────────────────────────────────

  /// Sign out and reset state.
  Future<void> signOut() async {
    await _authService.signOut();
    _userModel = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    _isOffline = false;
    notifyListeners();
  }

  // ─── Password Reset ─────────────────────────────────────

  /// Send password reset email.
  Future<bool> resetPassword(String email) async {
    try {
      _errorMessage = null;
      await _authService.sendPasswordResetEmail(email);
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  // ─── Helpers ─────────────────────────────────────────────

  /// Clear any displayed error.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Refresh user profile from Firestore.
  Future<void> refreshProfile() async {
    _userModel = await _authService.getCurrentUserProfile();
    notifyListeners();
  }

  /// Returns true for Firebase error codes that indicate a network problem.
  bool _isNetworkError(String code) {
    return code == 'unavailable' ||
        code == 'network-request-failed' ||
        code == 'deadline-exceeded';
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
