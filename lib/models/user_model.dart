class UserModel {
  final String id;
  final String email;
  final String fullName;
  final String? avatarUrl;
  final String? phone;
  final String? location;
  final String role; // 'buyer', 'shopper', 'admin', 'staff'
  final int trustScore;
  final bool isSuspended;

  UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    this.avatarUrl,
    this.phone,
    this.location,
    required this.role,
    this.trustScore = 0,
    this.isSuspended = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json, {String email = ''}) {
    return UserModel(
      id: json['id'] ?? '',
      email: email.isNotEmpty ? email : (json['email'] ?? ''),
      fullName: json['full_name'] ?? 'User',
      avatarUrl: json['avatar_url'],
      phone: json['phone'],
      location: json['location'],
      role: json['role'] ?? 'buyer',
      trustScore: json['trust_score'] ?? 0,
      isSuspended: json['is_suspended'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'avatar_url': avatarUrl,
      'phone': phone,
      'location': location,
      'role': role,
      'trust_score': trustScore,
      'is_suspended': isSuspended,
    };
  }
}
