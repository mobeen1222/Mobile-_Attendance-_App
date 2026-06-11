import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

/// Handles all Firebase Auth operations and Firestore user profile lookups.
///
/// This service is a pure logic layer — no UI or navigation.
/// State management (Provider) consumes this service and handles routing.
///
/// Offline Support:
///   - After a successful login the user profile is cached in SharedPreferences.
///   - When the device is offline, [getCurrentUserProfile] falls back to the
///     local cache so the app can still determine the user's role and route
///     them to the correct home screen.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─── SharedPreferences keys ──────────────────────────────
  static const _kUid = 'cached_uid';
  static const _kName = 'cached_name';
  static const _kEmail = 'cached_email';
  static const _kRole = 'cached_role';
  static const _kDeptId = 'cached_dept_id';
  static const _kPhone = 'cached_phone';
  static const _kIsActive = 'cached_is_active';

  // ─── Stream ──────────────────────────────────────────────

  /// Exposes the Firebase Auth state as a stream.
  /// Used by AuthProvider to reactively track login/logout.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Returns the currently signed-in Firebase user, or null.
  User? get currentUser => _auth.currentUser;

  // ─── Sign In ─────────────────────────────────────────────

  /// Sign in with email & password.
  /// Returns the [UserModel] with role info fetched from Firestore.
  /// Throws [AuthException] on failure.
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('🔐 AuthService: Attempting sign in for $email');

      // Step 1: Authenticate with Firebase Auth
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw AuthException('Authentication failed. No user returned.');
      }

      debugPrint(
        '🔐 AuthService: Firebase Auth success, UID: ${firebaseUser.uid}',
      );

      // Step 2: Fetch user profile + role from Firestore
      final UserModel userModel = await _fetchUserProfile(firebaseUser.uid);

      // Step 3: Cache the profile locally for offline use
      await _saveUserToCache(userModel);

      debugPrint(
        '🔐 AuthService: Profile loaded — role: ${userModel.role.name}',
      );

      return userModel;
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '❌ AuthService: FirebaseAuthException — code: ${e.code}, message: ${e.message}',
      );
      throw AuthException(_mapFirebaseAuthError(e.code));
    } on FirebaseException catch (e) {
      debugPrint(
        '❌ AuthService: FirebaseException — code: ${e.code}, message: ${e.message}',
      );
      throw AuthException(_mapFirebaseAuthError(e.code));
    } catch (e) {
      debugPrint(
        '❌ AuthService: Unexpected error — type: ${e.runtimeType}, message: $e',
      );
      if (e is AuthException) rethrow;
      throw AuthException('An unexpected error occurred: ${e.toString()}');
    }
  }

  // ─── Register (HOD creates accounts) ────────────────────

  /// Register a new user (called by HOD from admin panel).
  /// Creates Firebase Auth account + Firestore user document.
  Future<UserModel> registerUser({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required String departmentId,
    String? phone,
  }) async {
    FirebaseApp? tempApp;
    try {
      // Step 1: Create Firebase Auth account using a temporary app instance
      // to avoid signing out the current admin user session.
      tempApp = await Firebase.initializeApp(
        name: 'TemporaryUserCreationApp',
        options: Firebase.app().options,
      );

      final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
      final UserCredential credential = await tempAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw AuthException('Registration failed. No user returned.');
      }

      // Step 2: Create Firestore user document
      final now = DateTime.now();
      final UserModel userModel = UserModel(
        uid: firebaseUser.uid,
        name: name.trim(),
        email: email.trim(),
        role: role,
        departmentId: departmentId,
        phone: phone,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );

      await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .set(userModel.toFirestore());

      return userModel;
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ AuthService: Register error — ${e.code}');
      throw AuthException(_mapFirebaseAuthError(e.code));
    } on FirebaseException catch (e) {
      debugPrint('❌ AuthService: Register FirebaseException — ${e.code}');
      throw AuthException(_mapFirebaseAuthError(e.code));
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Registration failed: ${e.toString()}');
    } finally {
      if (tempApp != null) {
        await tempApp.delete();
      }
    }
  }

  // ─── Sign Out ────────────────────────────────────────────

  /// Sign out the current user and clear the local session cache.
  Future<void> signOut() async {
    await _auth.signOut();
    await _clearUserCache();
  }

  /// Returns true when a super admin user already exists in Firestore.
  Future<bool> hasSuperAdmin() async {
    final query = await _firestore
        .collection('users')
        .where('role', isEqualTo: UserRole.superAdmin.name)
        .limit(1)
        .get();
    return query.docs.isNotEmpty;
  }

  // ─── Password Reset ─────────────────────────────────────

  /// Send a password reset email.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e.code));
    } on FirebaseException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e.code));
    }
  }

  // ─── Firestore Lookup ───────────────────────────────────

  /// Fetch the user's profile document from the 'users' collection.
  /// This is where we get the role (HOD vs Teacher).
  ///
  /// If Firestore is unavailable (offline), falls back to the local cache.
  Future<UserModel> _fetchUserProfile(String uid) async {
    debugPrint('📄 AuthService: Fetching Firestore profile for UID: $uid');

    try {
      final DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(uid)
          .get();

      if (!doc.exists) {
        debugPrint('❌ AuthService: No document found in users/$uid');
        // Try cache before giving up
        final cached = await _loadUserFromCache();
        if (cached != null && cached.uid == uid) {
          debugPrint('📦 AuthService: Using cached profile (doc missing)');
          return cached;
        }
        throw AuthException(
          'User profile not found. Please contact the administrator.',
        );
      }

      debugPrint('✅ AuthService: Firestore document found — data: ${doc.data()}');
      return UserModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      // Network error — try the local cache
      if (e.code == 'unavailable' ||
          e.code == 'network-request-failed' ||
          e.message?.contains('network') == true) {
        debugPrint('📦 AuthService: Firestore offline — falling back to cache');
        final cached = await _loadUserFromCache();
        if (cached != null && cached.uid == uid) {
          return cached;
        }
      }
      rethrow;
    }
  }

  /// Public method to re-fetch the current user's profile.
  /// Useful for refreshing role/permissions after updates.
  ///
  /// Falls back to local cache when offline.
  Future<UserModel?> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      final profile = await _fetchUserProfile(user.uid);
      // Refresh cache with latest server data
      await _saveUserToCache(profile);
      return profile;
    } catch (e) {
      // If we can't reach Firestore at all, try the cache
      debugPrint('⚠️ AuthService: getCurrentUserProfile failed — $e');
      final cached = await _loadUserFromCache();
      if (cached != null && cached.uid == user.uid) {
        debugPrint('📦 AuthService: Returning cached profile');
        return cached;
      }
      return null;
    }
  }

  // ─── Local Cache (SharedPreferences) ────────────────────

  /// Persists essential user fields locally for offline session restore.
  Future<void> _saveUserToCache(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kUid, user.uid);
      await prefs.setString(_kName, user.name);
      await prefs.setString(_kEmail, user.email);
      await prefs.setString(_kRole, user.role.name);
      await prefs.setString(_kDeptId, user.departmentId);
      if (user.phone != null) await prefs.setString(_kPhone, user.phone!);
      await prefs.setBool(_kIsActive, user.isActive);
      debugPrint('💾 AuthService: User profile cached locally');
    } catch (e) {
      debugPrint('⚠️ AuthService: Failed to cache user profile — $e');
    }
  }

  /// Loads the cached user profile from SharedPreferences.
  /// Returns null if no cache exists.
  Future<UserModel?> _loadUserFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = prefs.getString(_kUid);
      final name = prefs.getString(_kName);
      final email = prefs.getString(_kEmail);
      final roleName = prefs.getString(_kRole);
      final deptId = prefs.getString(_kDeptId);

      if (uid == null || name == null || email == null || roleName == null) {
        return null;
      }

      final role = UserRole.values.firstWhere(
        (r) => r.name == roleName,
        orElse: () => UserRole.teacher,
      );

      return UserModel(
        uid: uid,
        name: name,
        email: email,
        role: role,
        departmentId: deptId ?? '',
        phone: prefs.getString(_kPhone),
        isActive: prefs.getBool(_kIsActive) ?? true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('⚠️ AuthService: Failed to load cached profile — $e');
      return null;
    }
  }

  /// Clears the local session cache (called on sign-out).
  Future<void> _clearUserCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kUid);
      await prefs.remove(_kName);
      await prefs.remove(_kEmail);
      await prefs.remove(_kRole);
      await prefs.remove(_kDeptId);
      await prefs.remove(_kPhone);
      await prefs.remove(_kIsActive);
      debugPrint('🗑️ AuthService: Local session cache cleared');
    } catch (e) {
      debugPrint('⚠️ AuthService: Failed to clear cache — $e');
    }
  }

  // ─── Error Mapping ──────────────────────────────────────

  /// Maps Firebase Auth error codes to user-friendly messages.
  String _mapFirebaseAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled. Contact the administrator.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please try again later.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-credential':
        return 'Invalid email or password. Please check and try again.';
      case 'channel-error':
        return 'No internet connection. Please check your network and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network and try again.';
      case 'unavailable':
        return 'Service temporarily unavailable. Please try again later.';
      default:
        return 'Authentication error ($code). Please try again.';
    }
  }
}

// ─── Custom Exception ───────────────────────────────────────

/// Custom exception for auth-related errors.
/// Provides user-friendly error messages.
class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}
