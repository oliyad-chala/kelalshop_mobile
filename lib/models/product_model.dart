import 'package:intl/intl.dart';

class ProductModel {
  final String id;
  final String shopperId;
  final String? categoryId;
  final String name;
  final String? description;
  final double price;
  final int stock;
  final String? location;
  final bool isAvailable;
  final bool isFeatured;
  final String? approvalStatus;
  final Map<String, dynamic>? attributes;
  final List<String> images;
  final String? primaryImageUrl;
  final String? shopperName;
  final String? shopperAvatarUrl;
  final int? shopperTrustScore;
  final String? shopperVerificationStatus;
  final double rating;
  final DateTime createdAt;

  ProductModel({
    required this.id,
    required this.shopperId,
    this.categoryId,
    required this.name,
    this.description,
    required this.price,
    this.stock = 0,
    this.location,
    this.isAvailable = true,
    this.isFeatured = false,
    this.approvalStatus = 'approved',
    this.attributes,
    this.images = const [],
    this.primaryImageUrl,
    this.shopperName,
    this.shopperAvatarUrl,
    this.shopperTrustScore,
    this.shopperVerificationStatus,
    this.rating = 0.0,
    required this.createdAt,
  });

  bool get isPriceOnCall => price <= 0;

  double get originalPrice => price > 0 ? (price * 1.15) : 0.0;

  String get formattedPrice {
    if (isPriceOnCall) {
      return 'Price on Call';
    }
    final formatter = NumberFormat('#,###');
    return 'Br ${formatter.format(price.toInt())}';
  }

  bool get isVerifiedShopper =>
      shopperVerificationStatus == 'verified' || (shopperTrustScore ?? 0) >= 0;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final imagesList = (json['product_images'] as List<dynamic>?)
            ?.map((img) => img['url'] as String)
            .toList() ??
        [];
    final primaryImg = (json['product_images'] as List<dynamic>?)
        ?.firstWhere((img) => img['is_primary'] == true, orElse: () => null)?['url'];

    final profile = json['profiles'] as Map<String, dynamic>?;
    final shopperProfile = profile?['shopper_profiles'] as Map<String, dynamic>? ??
        json['shopper_profiles'] as Map<String, dynamic>?;

    return ProductModel(
      id: json['id'] ?? '',
      shopperId: json['shopper_id'] ?? '',
      categoryId: json['category_id'],
      name: json['name'] ?? 'Product',
      description: json['description'],
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      stock: json['stock'] ?? 0,
      location: json['location'],
      isAvailable: json['is_available'] ?? true,
      isFeatured: json['is_featured'] ?? false,
      approvalStatus: json['approval_status'] ?? 'approved',
      attributes: json['attributes'] as Map<String, dynamic>?,
      images: imagesList,
      primaryImageUrl: primaryImg ?? (imagesList.isNotEmpty ? imagesList.first : null),
      shopperName: profile?['full_name'] ?? 'Verified Shopper',
      shopperAvatarUrl: profile?['avatar_url'],
      shopperTrustScore: profile?['trust_score'] ?? 0,
      shopperVerificationStatus: shopperProfile?['verification_status'] ?? 'verified',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shopper_id': shopperId,
      'category_id': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'stock': stock,
      'location': location,
      'is_available': isAvailable,
      'is_featured': isFeatured,
      'approval_status': approvalStatus,
      'attributes': attributes,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
