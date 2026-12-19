/// Shared form validators for auth and checkout.
class Validators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value, {int minLength = 8}) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < minLength) {
      return 'Minimum $minLength characters required';
    }
    return null;
  }

  static String? requiredField(String? value, {String label = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  /// Accepts Ethiopian (+251…) and general international numbers (9–15 digits).
  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Phone number is required';
    final digits = v.replaceAll(RegExp(r'[^\d+]'), '');
    final digitCount = digits.replaceAll('+', '').length;
    if (digitCount < 9 || digitCount > 15) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  /// Only buyer/shopper may be chosen from the mobile client.
  static String sanitizeSignupRole(String? role) {
    const allowed = {'buyer', 'shopper'};
    final normalized = (role ?? 'buyer').toLowerCase().trim();
    return allowed.contains(normalized) ? normalized : 'buyer';
  }
}
