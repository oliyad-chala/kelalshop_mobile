class ShopperModel {
  final String id;
  final String fullName;
  final String? businessName;
  final String? avatarUrl;
  final String initials;
  final bool isVerified;
  final String trustScore;
  final String bio;
  final int successfulImports;
  final List<String> specialties;
  final int? deliveryTimeDays;
  final String? subscriptionPlan;
  final bool isTopShopper;
  final String role;

  const ShopperModel({
    required this.id,
    required this.fullName,
    this.businessName,
    this.avatarUrl,
    required this.initials,
    this.isVerified = true,
    this.trustScore = '★ New',
    required this.bio,
    this.successfulImports = 0,
    this.specialties = const ['Electronics', 'Automotive', 'Consumer Goods'],
    this.deliveryTimeDays,
    this.subscriptionPlan,
    this.isTopShopper = false,
    this.role = 'shopper',
  });

  String get displayName {
    if (businessName != null && businessName!.trim().isNotEmpty) {
      return businessName!.trim();
    }
    return fullName.trim().isNotEmpty ? fullName.trim() : 'Verified Shopper';
  }

  String get deliveryInfo {
    if (deliveryTimeDays != null) {
      if (deliveryTimeDays == 0) return '⚡ Same day';
      if (deliveryTimeDays == 1) return '⚡ 1d delivery';
      return '📦 ${deliveryTimeDays}d delivery';
    }
    return '$successfulImports+ orders';
  }

  factory ShopperModel.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>? ?? json;
    final name = (profile['full_name'] as String?)?.trim() ?? 'Verified Shopper';
    final business = (json['business_name'] as String?)?.trim();

    // Prefer business name for initials if present
    final targetName = (business != null && business.isNotEmpty) ? business : name;
    final parts = targetName.split(' ').where((p) => p.isNotEmpty).toList();
    String calcInitials = 'S';
    if (parts.length >= 2) {
      calcInitials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      calcInitials = parts[0][0].toUpperCase();
    }

    final rawScore = profile['trust_score'];
    final scoreStr = (rawScore != null && rawScore.toString() != '0')
        ? '★ $rawScore'
        : (profile['trust_score'] != null ? '★ ${profile['trust_score']}' : '★ New');

    final rawBio = (json['bio'] as String?)?.trim();
    final cleanBio = (rawBio != null && rawBio.isNotEmpty)
        ? rawBio
        : 'Specialized in international imports. Secure and verified partner.';

    return ShopperModel(
      id: json['id']?.toString() ?? '',
      fullName: name,
      businessName: business,
      avatarUrl: profile['avatar_url'] as String?,
      initials: calcInitials,
      isVerified: json['verification_status'] == 'verified',
      trustScore: scoreStr,
      bio: cleanBio,
      successfulImports: (json['total_orders'] as num?)?.toInt() ??
          (json['successful_imports'] as num?)?.toInt() ?? 0,
      specialties: const ['Electronics', 'Automotive', 'Consumer Goods'],
      deliveryTimeDays: (json['delivery_time_days'] as num?)?.toInt(),
      subscriptionPlan: json['subscription_plan'] as String?,
      isTopShopper: json['is_top_shopper'] == true,
      role: (profile['role'] as String?) ?? 'shopper',
    );
  }

  // Pre-configured shoppers matching the verified database partners
  static List<ShopperModel> getSampleShoppers() {
    return const [
      ShopperModel(
        id: '3de39b00-8432-4dd4-b211-d09e5d64c714',
        fullName: 'Bami',
        businessName: 'Zowie wall',
        initials: 'ZW',
        isVerified: true,
        trustScore: '★ 100',
        bio: 'Specialized in international imports. Premium fast shipping partner.',
        successfulImports: 12,
        specialties: ['Electronics', 'Home Goods'],
        deliveryTimeDays: 1,
        subscriptionPlan: 'monthly',
        isTopShopper: true,
      ),
      ShopperModel(
        id: '790923d1-f03c-4c4a-bdfc-6fe762538075',
        fullName: 'Betelihem Berhanu',
        businessName: 'Betelihem Imports',
        initials: 'BB',
        isVerified: true,
        trustScore: '★ 100',
        bio: 'Verified importer specializing in luxury beauty and consumer goods.',
        successfulImports: 8,
        specialties: ['Beauty', 'Fashion'],
        deliveryTimeDays: 7,
        subscriptionPlan: 'monthly',
        isTopShopper: true,
      ),
      ShopperModel(
        id: '5ed84424-a3ab-44ee-82bb-5c0e254e23f1',
        fullName: 'Jafar San',
        businessName: 'Biftu mobile',
        initials: 'BM',
        isVerified: true,
        trustScore: '★ 100',
        bio: 'Top electronics and mobile gadget importer in Addis Ababa.',
        successfulImports: 15,
        specialties: ['Electronics', 'Mobiles'],
        deliveryTimeDays: 0,
        subscriptionPlan: 'monthly',
        isTopShopper: true,
      ),
      ShopperModel(
        id: '22366564-91e4-43ef-8e01-d907cd41f6bf',
        fullName: 'Daniel Worku',
        businessName: 'Bamly essentials',
        initials: 'BE',
        isVerified: true,
        trustScore: '★ 95',
        bio: 'Brings together everyday tech, stylish clothing, and quality self-care.',
        successfulImports: 5,
        specialties: ['Office & Tech'],
        deliveryTimeDays: 15,
        subscriptionPlan: 'free',
        isTopShopper: true,
      ),
    ];
  }
}
