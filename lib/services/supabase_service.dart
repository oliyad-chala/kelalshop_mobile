import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product_model.dart';
import '../models/category_model.dart';
import '../models/order_model.dart';
import '../models/shopper_model.dart';
import '../models/flash_deal_model.dart';

/// Typed failure so UI can show error vs empty without silent demo data.
class SupabaseServiceException implements Exception {
  final String message;
  final bool isNetworkError;
  SupabaseServiceException(this.message, {this.isNetworkError = false});

  @override
  String toString() => message;
}

/// Result bundle for product recommendations on the detail screen.
class SimilarProductsResult {
  final List<ProductModel> products;
  final bool hasSameCategoryMatches;

  const SimilarProductsResult({
    required this.products,
    required this.hasSameCategoryMatches,
  });
}

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  static const int defaultPageSize = 24;

  static const String _productSelectColumns = '''
    id, shopper_id, category_id, name, description, price, stock,
    location, is_available, is_featured, approval_status, attributes,
    created_at,
    product_images (url, is_primary, sort_order),
    profiles!products_shopper_id_fkey (
      full_name,
      avatar_url,
      trust_score,
      shopper_profiles (
        verification_status,
        business_name,
        total_orders,
        delivery_time_days
      )
    )
  ''';

  SupabaseServiceException _buildLoadException(
    String resourceName,
    Object error,
  ) {
    if (error is PostgrestException) {
      return SupabaseServiceException(
        'Unable to load $resourceName right now. Please try again later.',
        isNetworkError: false,
      );
    }
    final text = error.toString().toLowerCase();
    final isNetwork = text.contains('socketexception') ||
        text.contains('clientexception') ||
        text.contains('failed host lookup') ||
        text.contains('network') ||
        text.contains('timeout');
    return SupabaseServiceException(
      isNetwork
          ? 'Unable to load $resourceName. Check your connection and try again.'
          : 'Unable to load $resourceName right now. Please try again later.',
      isNetworkError: isNetwork,
    );
  }

  /// Fetch approved available products with optional filters and pagination.
  Future<List<ProductModel>> getProducts({
    String? categoryId,
    String? searchQuery,
    int page = 0,
    int pageSize = defaultPageSize,
  }) async {
    try {
      final from = page * pageSize;
      final to = from + pageSize - 1;

      var query = _client
          .from('products')
          .select(_productSelectColumns)
          .eq('is_available', true)
          .eq('approval_status', 'approved');

      if (categoryId != null && categoryId.isNotEmpty) {
        query = query.eq('category_id', categoryId);
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        // Strip PostgREST filter delimiters so .or() syntax stays valid.
        final safe = searchQuery
            .trim()
            .replaceAll(RegExp(r'[,()*%]'), ' ')
            .trim();
        if (safe.isNotEmpty) {
          query = query.or('name.ilike.%$safe%,description.ilike.%$safe%');
        }
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(from, to);

      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => ProductModel.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching products from Supabase: $e');
      throw _buildLoadException('products', e);
    }
  }

  /// Fetches similar products: same category first, falling back to same shopper / recent items.
  Future<SimilarProductsResult> getSimilarProducts({
    required String productId,
    String? categoryId,
    String? shopperId,
    int limit = 6,
  }) async {
    try {
      final results = <ProductModel>[];
      final seenIds = <String>{productId};

      if (categoryId != null && categoryId.isNotEmpty) {
        final categoryResponse = await _client
            .from('products')
            .select(_productSelectColumns)
            .eq('is_available', true)
            .eq('approval_status', 'approved')
            .eq('category_id', categoryId)
            .neq('id', productId)
            .order('created_at', ascending: false)
            .limit(limit);

        for (final item in (categoryResponse as List<dynamic>)) {
          final product = ProductModel.fromJson(item);
          if (seenIds.add(product.id)) {
            results.add(product);
          }
        }
      }

      final hasSameCategoryMatches = results.isNotEmpty;

      if (results.length < limit) {
        final fallbackResponse = await _client
            .from('products')
            .select(_productSelectColumns)
            .eq('is_available', true)
            .eq('approval_status', 'approved')
            .neq('id', productId)
            .order('created_at', ascending: false)
            .limit(limit * 2);

        final extras = (fallbackResponse as List<dynamic>)
            .map((item) => ProductModel.fromJson(item))
            .where((p) => seenIds.add(p.id))
            .toList();

        if (shopperId != null && shopperId.isNotEmpty) {
          extras.sort((a, b) {
            final aSame = a.shopperId == shopperId ? 1 : 0;
            final bSame = b.shopperId == shopperId ? 1 : 0;
            return bSame.compareTo(aSame);
          });
        }

        for (final product in extras) {
          if (results.length >= limit) break;
          results.add(product);
        }
      }

      return SimilarProductsResult(
        products: results,
        hasSameCategoryMatches: hasSameCategoryMatches,
      );
    } catch (e) {
      debugPrint('Error fetching similar products: $e');
      return const SimilarProductsResult(
        products: [],
        hasSameCategoryMatches: false,
      );
    }
  }

  Future<List<CategoryModel>> getCategories() async {
    try {
      final response =
          await _client.from('categories').select('id, name, slug, icon').order('name');
      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => CategoryModel.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching categories: $e');
      throw _buildLoadException('categories', e);
    }
  }

  /// Creates an order. Requires an authenticated buyer — never uses guest IDs.
  Future<bool> createOrder({
    required String productId,
    required String shopperId,
    required double amount,
    required double shippingFee,
    String? notes,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw SupabaseServiceException('Please sign in to place an order.');
      }

      await _client.from('orders').insert({
        'product_id': productId,
        'buyer_id': user.id,
        'shopper_id': shopperId,
        'amount': amount,
        'shipping_fee': shippingFee,
        'status': 'pending',
        'notes': notes ?? 'Direct payment on delivery',
      });
      return true;
    } on SupabaseServiceException {
      rethrow;
    } catch (e) {
      debugPrint('Error creating order: $e');
      return false;
    }
  }

  Future<List<OrderModel>> getMyOrders() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return [];

      final response = await _client.from('orders').select('''
        id, product_id, buyer_id, shopper_id, amount, shipping_fee, status,
        notes, created_at, updated_at,
        products (
          name,
          product_images (url)
        ),
        shopper:profiles!orders_shopper_id_fkey (
          full_name,
          phone
        )
      ''').eq('buyer_id', user.id).order('created_at', ascending: false);

      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => OrderModel.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching orders: $e');
      throw _buildLoadException('your orders', e);
    }
  }

  Future<FlashDealModel?> getActiveFlashDeal() async {
    try {
      final now = DateTime.now().toIso8601String();
      final response = await _client
          .from('flash_deals')
          .select('*, products(name)')
          .eq('is_active', true)
          .gt('ends_at', now)
          .order('discount_percent', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response != null) {
        return FlashDealModel.fromJson(response);
      }
    } catch (e) {
      debugPrint('Error fetching active flash deal: $e');
    }
    return null;
  }

  Future<List<ShopperModel>> getShoppers() async {
    try {
      final response = await _client
          .from('shopper_profiles')
          .select('''
            *,
            profiles (
              full_name,
              avatar_url,
              trust_score,
              role
            )
          ''')
          .eq('verification_status', 'verified')
          .eq('is_top_shopper', true)
          .limit(20);

      final List<dynamic> data = response as List<dynamic>;
      final list = data
          .map((json) => ShopperModel.fromJson(json))
          .where((s) => s.role == 'shopper' || s.businessName != null)
          .toList();

      list.sort((a, b) {
        final scoreA =
            int.tryParse(a.trustScore.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        final scoreB =
            int.tryParse(b.trustScore.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        if (scoreB != scoreA) return scoreB.compareTo(scoreA);
        return (b.businessName != null ? 1 : 0)
            .compareTo(a.businessName != null ? 1 : 0);
      });

      return list;
    } catch (e) {
      debugPrint('Error fetching top shoppers from Supabase: $e');
      throw _buildLoadException('shoppers', e);
    }
  }
}
