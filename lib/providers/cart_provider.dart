import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../models/product_model.dart';
import '../models/cart_item_model.dart';
import '../services/supabase_service.dart';

class CartProvider extends ChangeNotifier {
  final Map<String, CartItemModel> _items = {};
  final SupabaseService _supabaseService = SupabaseService();
  bool _isCheckingOut = false;

  Map<String, CartItemModel> get items => {..._items};
  List<CartItemModel> get itemsList => _items.values.toList();
  bool get isCheckingOut => _isCheckingOut;

  int get totalItemCount {
    int total = 0;
    _items.forEach((_, item) {
      total += item.quantity;
    });
    return total;
  }

  double get subtotal {
    double total = 0.0;
    _items.forEach((_, item) {
      total += item.totalPrice;
    });
    return total;
  }

  double get deliveryFee => _items.isEmpty ? 0.0 : 150.0;

  double get grandTotal => subtotal + deliveryFee;

  String get formattedSubtotal {
    return 'Br ${NumberFormat('#,###').format(subtotal.toInt())}';
  }

  String get formattedDeliveryFee {
    return 'Br ${NumberFormat('#,###').format(deliveryFee.toInt())}';
  }

  String get formattedGrandTotal {
    return 'Br ${NumberFormat('#,###').format(grandTotal.toInt())}';
  }

  bool isInCart(String productId) => _items.containsKey(productId);

  void addItem(ProductModel product) {
    if (_items.containsKey(product.id)) {
      _items[product.id]!.quantity += 1;
    } else {
      _items[product.id] = CartItemModel(
        id: 'cart-${product.id}',
        productId: product.id,
        quantity: 1,
        product: product,
      );
    }
    notifyListeners();
  }

  void incrementQuantity(String productId) {
    if (_items.containsKey(productId)) {
      _items[productId]!.quantity += 1;
      notifyListeners();
    }
  }

  void decrementQuantity(String productId) {
    if (!_items.containsKey(productId)) return;
    if (_items[productId]!.quantity > 1) {
      _items[productId]!.quantity -= 1;
    } else {
      _items.remove(productId);
    }
    notifyListeners();
  }

  void removeItem(String productId) {
    _items.remove(productId);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }

  Future<bool> checkoutDirectPayment({String? notes}) async {
    if (_items.isEmpty) return false;
    _isCheckingOut = true;
    notifyListeners();

    bool allSuccess = true;
    try {
      for (final item in _items.values) {
        final success = await _supabaseService.createOrder(
          productId: item.productId,
          shopperId: item.product.shopperId,
          amount: item.totalPrice,
          shippingFee: deliveryFee / _items.length,
          notes: notes,
        );
        if (!success) allSuccess = false;
      }

      if (allSuccess) {
        clearCart();
      }
    } catch (e) {
      debugPrint('Checkout error: $e');
      allSuccess = false;
    } finally {
      _isCheckingOut = false;
      notifyListeners();
    }

    return allSuccess;
  }
}
