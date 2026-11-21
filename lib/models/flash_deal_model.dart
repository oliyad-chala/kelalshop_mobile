class FlashDealModel {
  final String id;
  final String productId;
  final String shopperId;
  final int discountPercent;
  final DateTime endsAt;
  final bool isActive;
  final String? productName;

  const FlashDealModel({
    required this.id,
    required this.productId,
    required this.shopperId,
    required this.discountPercent,
    required this.endsAt,
    this.isActive = true,
    this.productName,
  });

  factory FlashDealModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val is String) {
        return DateTime.tryParse(val) ?? DateTime.now();
      }
      return DateTime.now();
    }

    final product = json['products'] as Map<String, dynamic>?;

    return FlashDealModel(
      id: json['id']?.toString() ?? '',
      productId: json['product_id']?.toString() ?? '',
      shopperId: json['shopper_id']?.toString() ?? '',
      discountPercent: (json['discount_percent'] as num?)?.toInt() ?? 0,
      endsAt: parseDate(json['ends_at']),
      isActive: json['is_active'] == true,
      productName: product?['name'] as String?,
    );
  }

  bool get isCurrentlyActive {
    return isActive && endsAt.isAfter(DateTime.now());
  }

  Duration get remainingDuration {
    final now = DateTime.now();
    if (endsAt.isAfter(now)) {
      return endsAt.difference(now);
    }
    return Duration.zero;
  }
}
