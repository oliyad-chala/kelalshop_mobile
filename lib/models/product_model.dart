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
  final String? shopperBusinessName;
  final String? shopperAvatarUrl;
  final String? shopperPhone;
  final String? contactPhone;
  final int? shopperTrustScore;
  final String? shopperVerificationStatus;
  final int? shopperTotalOrders;
  final int? shopperDeliveryDays;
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
    this.shopperBusinessName,
    this.shopperAvatarUrl,
    this.shopperPhone,
    this.contactPhone,
    this.shopperTrustScore,
    this.shopperVerificationStatus,
    this.shopperTotalOrders,
    this.shopperDeliveryDays,
    this.rating = 0.0,
    required this.createdAt,
  });

  bool get isPriceOnCall =>
      price <= 0 || attributes?['price_type']?.toString() == 'on_call';

  double get originalPrice {
    final raw = attributes?['original_price'];
    if (raw is num && raw.toDouble() > price) {
      return raw.toDouble();
    }
    return 0.0;
  }

  String get formattedPrice {
    if (isPriceOnCall) {
      return 'Price on Call';
    }
    final formatter = NumberFormat('#,###');
    return 'Br ${formatter.format(price.toInt())}';
  }

  bool get isVerifiedShopper => shopperVerificationStatus == 'verified';

  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is List && value.isNotEmpty && value.first is Map) {
      return Map<String, dynamic>.from(value.first as Map);
    }
    return null;
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawImages = json['product_images'] as List<dynamic>? ?? [];
    final imagesList = rawImages
        .map((img) => (img is Map ? img['url'] : null)?.toString())
        .whereType<String>()
        .where((url) => url.isNotEmpty)
        .toList();

    String? primaryImg;
    for (final img in rawImages) {
      if (img is Map && img['is_primary'] == true && img['url'] != null) {
        primaryImg = img['url'].toString();
        break;
      }
    }

    final profile = _asMap(json['profiles']);
    final shopperProfile = _asMap(profile?['shopper_profiles']) ??
        _asMap(json['shopper_profiles']);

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
      shopperName: profile?['full_name'] ?? 'Shopper',
      shopperBusinessName: shopperProfile?['business_name']?.toString(),
      shopperAvatarUrl: profile?['avatar_url'],
      shopperPhone: profile?['phone']?.toString(),
      contactPhone: json['contact_phone']?.toString(),
      shopperTrustScore: profile?['trust_score'] ?? 0,
      shopperVerificationStatus:
          shopperProfile?['verification_status']?.toString(),
      shopperTotalOrders: (shopperProfile?['total_orders'] as num?)?.toInt(),
      shopperDeliveryDays:
          (shopperProfile?['delivery_time_days'] as num?)?.toInt(),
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
