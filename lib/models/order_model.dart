import 'package:intl/intl.dart';

class OrderModel {
  final String id;
  final String? productId;
  final String buyerId;
  final String shopperId;
  final double amount;
  final String status; // pending, accepted, shipped, delivered, cancelled, disputed
  final double shippingFee;
  final double shippingDiscount;
  final String? productName;
  final String? productImageUrl;
  final String? buyerName;
  final String? shopperName;
  final String? shopperPhone;
  final DateTime createdAt;

  OrderModel({
    required this.id,
    this.productId,
    required this.buyerId,
    required this.shopperId,
    required this.amount,
    required this.status,
    this.shippingFee = 0.0,
    this.shippingDiscount = 0.0,
    this.productName,
    this.productImageUrl,
    this.buyerName,
    this.shopperName,
    this.shopperPhone,
    required this.createdAt,
  });

  String get formattedTotal {
    final formatter = NumberFormat('#,###');
    final total = amount + shippingFee - shippingDiscount;
    return 'Br ${formatter.format(total.toInt())}';
  }

  String get formattedDate {
    return DateFormat('MMM dd, yyyy').format(createdAt);
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final product = json['products'] as Map<String, dynamic>?;
    final imagesList = (product?['product_images'] as List<dynamic>?)
            ?.map((img) => img['url'] as String)
            .toList() ??
        [];

    return OrderModel(
      id: json['id'] ?? '',
      productId: json['product_id'],
      buyerId: json['buyer_id'] ?? '',
      shopperId: json['shopper_id'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'pending',
      shippingFee: (json['shipping_fee'] as num?)?.toDouble() ?? 0.0,
      shippingDiscount: (json['shipping_discount'] as num?)?.toDouble() ?? 0.0,
      productName: product?['name'] ?? 'Ordered Product',
      productImageUrl: imagesList.isNotEmpty ? imagesList.first : null,
      buyerName: json['buyer']?['full_name'],
      shopperName: json['shopper']?['full_name'],
      shopperPhone: json['shopper']?['phone'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }
}
