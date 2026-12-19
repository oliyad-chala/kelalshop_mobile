import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import '../utils/validators.dart';

class AuthService {
  final SupabaseClient _client = Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;
  bool get isAuthenticated => _client.auth.currentUser != null;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Prefer `profiles.role` from the database over client metadata.
  Future<UserModel?> getCurrentUserProfile() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final response = await _client
          .from('profiles')
          .select(
            'id, full_name, avatar_url, phone, location, role, trust_score, is_suspended',
          )
          .eq('id', user.id)
          .maybeSingle();

      if (response != null) {
        return UserModel.fromJson(response, email: user.email ?? '');
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }

    // Fallback only when profile row is missing — never elevate to admin.
    return UserModel(
      id: user.id,
      email: user.email ?? '',
      fullName: user.userMetadata?['full_name'] ?? 'User',
      phone: user.userMetadata?['phone']?.toString(),
      role: Validators.sanitizeSignupRole(
        user.userMetadata?['role']?.toString(),
      ),
    );
  }

  Future<String?> signIn({required String email, required String password}) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (response.user != null) return null;
      return 'Login failed. Please verify your credentials.';
    } on AuthException catch (e) {
      debugPrint('Sign in AuthException: ${e.message}');
      return e.message;
    } catch (e) {
      debugPrint('Sign in unexpected error: $e');
      return 'Unable to sign in. Please try again.';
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
      // Client may only request buyer or shopper; admin must be set server-side.
      final safeRole = Validators.sanitizeSignupRole(role);

      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': phone?.trim(),
          'role': safeRole,
        },
      );
      if (response.user != null) return null;
      return 'Signup could not be completed.';
    } on AuthException catch (e) {
      debugPrint('Sign up AuthException: ${e.message}');
      return e.message;
    } catch (e) {
      debugPrint('Sign up error: $e');
      return 'Unable to create account. Please try again.';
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

  Future<String?> changePassword({required String newPassword}) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Unable to update password right now. Please try again.';
    }
  }

  Future<String?> updateProfile({
    String? fullName,
    String? phone,
    String? location,
  }) async {
    final user = currentUser;
    if (user == null) return 'Please sign in first.';
    try {
      final updates = <String, dynamic>{};
      if (fullName != null && fullName.trim().isNotEmpty) {
        updates['full_name'] = fullName.trim();
      }
      if (phone != null) {
        updates['phone'] = phone.trim().isEmpty ? null : phone.trim();
      }
      if (location != null) {
        updates['location'] = location.trim().isEmpty ? null : location.trim();
      }
      if (updates.isNotEmpty) {
        await _client.from('profiles').update(updates).eq('id', user.id);
      }
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return 'Unable to update profile. Please try again.';
    }
  }

  Future<({String? url, String? error})> uploadAvatar({
    required Uint8List bytes,
    required String fileExt,
  }) async {
    final user = currentUser;
    if (user == null) {
      return (url: null, error: 'Please sign in first.');
    }
    try {
      final cleanExt = fileExt.toLowerCase().replaceAll('.', '');
      final ext = cleanExt.isEmpty ? 'jpg' : cleanExt;
      final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
      final path =
          'avatars/${user.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await _client.storage.from('avatars').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: mime, upsert: true),
          );

      final publicUrl = _client.storage.from('avatars').getPublicUrl(path);
      await _client
          .from('profiles')
          .update({'avatar_url': publicUrl}).eq('id', user.id);

      return (url: publicUrl, error: null);
    } on StorageException catch (e) {
      return (url: null, error: e.message);
    } on PostgrestException catch (e) {
      return (url: null, error: e.message);
    } catch (e) {
      return (url: null, error: 'Unable to upload photo. Please try again.');
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
