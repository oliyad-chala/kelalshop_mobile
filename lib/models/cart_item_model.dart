import 'product_model.dart';

class CartItemModel {
  final String id;
  final String productId;
  int quantity;
  final ProductModel product;

  CartItemModel({
    required this.id,
    required this.productId,
    this.quantity = 1,
    required this.product,
  });

  double get totalPrice => product.price * quantity;

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    return CartItemModel(
      id: json['id'] ?? '',
      productId: json['product_id'] ?? '',
      quantity: json['quantity'] ?? 1,
      product: ProductModel.fromJson(json['products'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product_id': productId,
      'quantity': quantity,
    };
  }
}
