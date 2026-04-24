import 'package:supabase_flutter/supabase_flutter.dart';
import 'user_profile_service.dart';

class AuthService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Sign up with email and password
  static Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String phone,
  }) async {
    try { 
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'display_name': displayName, 'phone': phone},
      );

      final createdUserId = response.user?.id;
      if (createdUserId != null) {
        await _supabase.from('user_profiles').upsert({
          'id': createdUserId,
          'display_name': displayName,
          'phone': phone,
        }, onConflict: 'id');
      }

      return response;
    } catch (e) {
      throw Exception('Sign up failed: $e');
    }
  }

  // Sign in with email and password
  static Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return response;
    } catch (e) {
      throw Exception('Sign in failed: $e');
    }
  }

  // Sign in with Google
  static Future<bool> signInWithGoogle() async {
    try {
      final response = await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'findamn://callback',
      );
      return response;
    } catch (e) {
      throw Exception('Google sign in failed: $e');
    }
  }

  // Sign out
  static Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      throw Exception('Sign out failed: $e');
    }
  }

  // Get current user
  static User? getCurrentUser() {
    return _supabase.auth.currentUser;
  }

  // Check if user is authenticated
  static bool isAuthenticated() {
    return _supabase.auth.currentUser != null;
  }

  // Return current session diagnostics
  static Map<String, dynamic> getSessionInfo() {
    final session = _supabase.auth.currentSession;
    return {
      'isSignedIn': _supabase.auth.currentUser != null,
      'userId': _supabase.auth.currentUser?.id,
      'email': _supabase.auth.currentUser?.email,
      'accessTokenExists': session?.accessToken != null,
      'accessTokenExpiresAt': session?.expiresAt,
      'accessTokenTtlSeconds': session?.expiresIn,
      'refreshTokenExists': session?.refreshToken != null,
      'tokenType': session?.tokenType,
      'sessionUserId': session?.user.id,
    };
  }

  // Listen to auth state changes
  static Stream<AuthState> get authStateChanges {
    return _supabase.auth.onAuthStateChange;
  }

  // Reset password
  static Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } catch (e) {
      throw Exception('Password reset failed: $e');
    }
  }

  // Update password (for password reset flow)
  static Future<void> updatePassword(String newPassword) async {
    try {
      await _supabase.auth.updateUser(UserAttributes(password: newPassword));
    } catch (e) {
      throw Exception('Password update failed: $e');
    }
  }

  // Update user profile
  static Future<void> updateUserProfile({
    String? displayName,
    String? phone,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (displayName != null) updates['display_name'] = displayName;
      if (phone != null) updates['phone'] = phone;

      if (updates.isNotEmpty) {
        await _supabase.auth.updateUser(UserAttributes(data: updates));
      }

      await UserProfileService.createOrUpdateProfile(
        displayName: displayName,
        phone: phone,
      );
    } catch (e) {
      throw Exception('Profile update failed: $e');
    }
  }
}
