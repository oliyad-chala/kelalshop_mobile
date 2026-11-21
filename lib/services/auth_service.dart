import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthService {
  final SupabaseClient _client = Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;
  bool get isAuthenticated => _client.auth.currentUser != null;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<UserModel?> getCurrentUserProfile() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final response = await _client
          .from('profiles')
          .select('*')
          .eq('id', user.id)
          .maybeSingle();

      if (response != null) {
        return UserModel.fromJson(response, email: user.email ?? '');
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }

    return UserModel(
      id: user.id,
      email: user.email ?? '',
      fullName: user.userMetadata?['full_name'] ?? 'User',
      role: user.userMetadata?['role'] ?? 'buyer',
    );
  }

  Future<String?> signIn({required String email, required String password}) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user != null) return null;
      return 'Login failed. Please verify your credentials.';
    } on AuthException catch (e) {
      debugPrint('Sign in AuthException: ${e.message}');
      return e.message;
    } catch (e) {
      debugPrint('Sign in unexpected error: $e');
      return e.toString();
    }
  }

  Future<String?> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String role = 'buyer',
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          'phone': phone,
          'role': role,
        },
      );
      if (response.user != null) return null;
      return 'Signup could not be completed.';
    } on AuthException catch (e) {
      debugPrint('Sign up AuthException: ${e.message}');
      return e.message;
    } catch (e) {
      debugPrint('Sign up error: $e');
      return e.toString();
    }
  }

  Future<String?> verifyOtp({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.signup,
      );
      if (response.user != null) return null;
      return 'Invalid verification code. Please check and try again.';
    } on AuthException catch (e) {
      debugPrint('OTP AuthException: ${e.message}');
      return e.message;
    } catch (e) {
      debugPrint('Verify OTP error: $e');
      return e.toString();
    }
  }

  Future<String?> resendOtp({required String email}) async {
    try {
      await _client.auth.resend(
        email: email,
        type: OtpType.signup,
      );
      return null;
    } on AuthException catch (e) {
      debugPrint('Resend OTP AuthException: ${e.message}');
      return e.message;
    } catch (e) {
      debugPrint('Resend OTP error: $e');
      return e.toString();
    }
  }

  Future<String?> signInWithGoogle() async {
    try {
      final success = await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : 'kelalshop://login-callback',
      );
      return success ? null : 'Google sign-in was cancelled or failed.';
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      return e.toString();
    }
  }

  Future<String?> resetPassword({required String email}) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
