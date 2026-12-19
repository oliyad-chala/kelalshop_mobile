import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthResult {
  final String? error;
  AuthResult({this.error});
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  UserModel? _user;
  bool _isLoading = false;
  final Set<String> _wishlistProductIds = {};

  UserModel? get user => _user;
  bool get isAuthenticated => _authService.isAuthenticated;
  bool get isLoading => _isLoading;
  Set<String> get wishlistProductIds => _wishlistProductIds;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    _isLoading = true;
    notifyListeners();

    _user = await _authService.getCurrentUserProfile();
    _authService.authStateChanges.listen((_) async {
      _user = await _authService.getCurrentUserProfile();
      notifyListeners();
    });

    _isLoading = false;
    notifyListeners();
  }

  bool isWishlisted(String productId) => _wishlistProductIds.contains(productId);

  void toggleWishlist(String productId) {
    if (_wishlistProductIds.contains(productId)) {
      _wishlistProductIds.remove(productId);
    } else {
      _wishlistProductIds.add(productId);
    }
    notifyListeners();
  }

  Future<String?> signIn({required String email, required String password}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final error = await _authService.signIn(email: email, password: password);
      if (error == null) {
        _user = await _authService.getCurrentUserProfile();
        if (_user?.isSuspended == true) {
          await _authService.signOut();
          _user = null;
          return 'Your account has been suspended. Please contact support.';
        }
      }
      return error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AuthResult> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    String role = 'buyer',
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final error = await _authService.signUp(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        role: role,
      );
      if (error == null) {
        _user = await _authService.getCurrentUserProfile();
      }
      return AuthResult(error: error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> verifyOtp({required String email, required String token}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final error = await _authService.verifyOtp(email: email, token: token);
      if (error == null) {
        _user = await _authService.getCurrentUserProfile();
      }
      return error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> resendOtp({required String email}) async {
    return await _authService.resendOtp(email: email);
  }

  Future<String?> signInWithGoogle() async {
    _isLoading = true;
    notifyListeners();
    try {
      final error = await _authService.signInWithGoogle();
      if (error == null) {
        _user = await _authService.getCurrentUserProfile();
      }
      return error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> resetPassword(String email) async {
    _isLoading = true;
    notifyListeners();
    try {
      return await _authService.resetPassword(email: email);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfile() async {
    _user = await _authService.getCurrentUserProfile();
    notifyListeners();
  }

  Future<String?> updateProfile({
    String? fullName,
    String? phone,
    String? location,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final err = await _authService.updateProfile(
        fullName: fullName,
        phone: phone,
        location: location,
      );
      if (err == null) {
        _user = await _authService.getCurrentUserProfile();
      }
      return err;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> uploadAvatar({
    required Uint8List bytes,
    required String fileExt,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _authService.uploadAvatar(
        bytes: bytes,
        fileExt: fileExt,
      );
      if (res.error == null) {
        _user = await _authService.getCurrentUserProfile();
      }
      return res.error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> changePassword(String newPassword) async {
    _isLoading = true;
    notifyListeners();
    try {
      return await _authService.changePassword(newPassword: newPassword);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Backward compatibility alias
  Future<bool> login(String email, String password) async {
    final error = await signIn(email: email, password: password);
    return error == null;
  }

  // Backward compatibility alias
  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    final res = await signUp(
      fullName: fullName,
      phone: phone ?? '',
      email: email,
      password: password,
    );
    return res.error == null;
  }

  Future<void> logout() async {
    await _authService.signOut();
    _user = null;
    _wishlistProductIds.clear();
    notifyListeners();
  }
}
