import 'dart:async';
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

/// Chat message record from Supabase `messages`.
class ChatMessageModel {
  final String id;
  final String senderId;
  final String recipientId;
  final String? productId;
  final String content;
  final bool read;
  final DateTime createdAt;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.recipientId,
    this.productId,
    required this.content,
    this.read = false,
    required this.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      recipientId: json['recipient_id']?.toString() ?? '',
      productId: json['product_id']?.toString(),
      content: json['content']?.toString() ?? '',
      read: json['read'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Conversation list summary between the current user and a peer.
class ConversationSummaryModel {
  final String peerId;
  final String peerName;
  final String? peerAvatarUrl;
  final String lastMessage;
  final DateTime lastMessageAt;
  final int unreadCount;
  final String? lastProductId;

  const ConversationSummaryModel({
    required this.peerId,
    required this.peerName,
    this.peerAvatarUrl,
    required this.lastMessage,
    required this.lastMessageAt,
    this.unreadCount = 0,
    this.lastProductId,
  });
}

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  static const int defaultPageSize = 24;

  // In-memory cache so temporary connectivity drops do not wipe loaded feeds.
  static List<ProductModel>? _cachedAllProducts;
  static List<CategoryModel>? _cachedCategories;

  bool _isTransientNetworkError(Object error) {
    if (error is TimeoutException) return true;
    final text = error.toString().toLowerCase();
    return text.contains('socketexception') ||
        text.contains('clientexception') ||
        text.contains('failed host lookup') ||
        text.contains('connection') ||
        text.contains('network') ||
        text.contains('timeout');
  }

  Future<T> _withNetworkRetry<T>(Future<T> Function() action) async {
    const delays = [Duration(milliseconds: 400), Duration(milliseconds: 900)];
    var attempt = 0;
    while (true) {
      try {
        return await action().timeout(const Duration(seconds: 12));
      } catch (e) {
        if (attempt >= delays.length || !_isTransientNetworkError(e)) {
          rethrow;
        }
        await Future.delayed(delays[attempt]);
        attempt++;
      }
    }
  }

  static const String _productSelectColumns = '''
    id, shopper_id, category_id, name, description, price, stock,
    location, is_available, is_featured, approval_status, attributes,
    contact_phone, created_at,
    product_images (url, is_primary, sort_order),
    profiles!products_shopper_id_fkey (
      full_name,
      avatar_url,
      phone,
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
    final isNetwork = _isTransientNetworkError(error);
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
    final isUnfilteredDefault = page == 0 &&
        (categoryId == null || categoryId.isEmpty) &&
        (searchQuery == null || searchQuery.trim().isEmpty);

    try {
      final list = await _withNetworkRetry(() async {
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
      });

      if (isUnfilteredDefault) {
        _cachedAllProducts = list;
      }
      return list;
    } catch (e) {
      debugPrint('Error fetching products from Supabase: $e');
      if (isUnfilteredDefault &&
          _cachedAllProducts != null &&
          _cachedAllProducts!.isNotEmpty &&
          _isTransientNetworkError(e)) {
        return _cachedAllProducts!;
      }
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
      final list = await _withNetworkRetry(() async {
        final response = await _client
            .from('categories')
            .select('id, name, slug, icon')
            .order('name');
        final List<dynamic> data = response as List<dynamic>;
        return data.map((json) => CategoryModel.fromJson(json)).toList();
      });
      _cachedCategories = list;
      return list;
    } catch (e) {
      debugPrint('Error fetching categories: $e');
      if (_cachedCategories != null &&
          _cachedCategories!.isNotEmpty &&
          _isTransientNetworkError(e)) {
        return _cachedCategories!;
      }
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

  /// Fetch current user's order and review counts for ProfileScreen.
  Future<({int ordersCount, int reviewsCount})> getMyAccountStats() async {
    final user = _client.auth.currentUser;
    if (user == null) return (ordersCount: 0, reviewsCount: 0);

    var ordersCount = 0;
    var reviewsCount = 0;

    try {
      final ordersResp = await _client
          .from('orders')
          .select('id')
          .eq('buyer_id', user.id);
      ordersCount = (ordersResp as List<dynamic>).length;
    } catch (e) {
      debugPrint('Error counting orders: $e');
    }

    try {
      final reviewsResp = await _client
          .from('reviews')
          .select('id')
          .eq('reviewer_id', user.id);
      reviewsCount = (reviewsResp as List<dynamic>).length;
    } catch (e) {
      debugPrint('Error counting reviews: $e');
    }

    return (ordersCount: ordersCount, reviewsCount: reviewsCount);
  }

  /// Fetch the authenticated user's shopper_profiles record, if any.
  Future<Map<String, dynamic>?> getMySellerProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    try {
      final response = await _client
          .from('shopper_profiles')
          .select('*')
          .eq('id', user.id)
          .maybeSingle();
      return response;
    } catch (e) {
      debugPrint('Error fetching seller profile: $e');
      return null;
    }
  }

  /// Creates or updates shopper_profiles onboarding application.
  Future<String?> applyAsSeller({
    required String businessName,
    required String bio,
    int deliveryTimeDays = 7,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return 'Please sign in first.';
    try {
      await _client.from('shopper_profiles').upsert({
        'id': user.id,
        'business_name': businessName.trim(),
        'bio': bio.trim(),
        'delivery_time_days': deliveryTimeDays,
        'verification_status': 'pending',
        'agreed_to_terms': true,
      });
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return 'Unable to submit seller profile right now.';
    }
  }

  /// Fetch all products listed by the authenticated user (any approval status).
  Future<List<ProductModel>> getMyProductListings() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];
    try {
      final response = await _withNetworkRetry(() async {
        return await _client
            .from('products')
            .select(_productSelectColumns)
            .eq('shopper_id', user.id)
            .order('created_at', ascending: false);
      });
      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => ProductModel.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching seller listings: $e');
      throw _buildLoadException('your listings', e);
    }
  }

  /// Create a new product listing and upload any attached photos to Storage.
  Future<({String? productId, String? error})> createProductListing({
    required String name,
    required String categoryId,
    required double price,
    required bool isPriceOnCall,
    required int stock,
    required String location,
    required String description,
    String? condition,
    String? brandOrMaterial,
    String? contactPhone,
    List<({Uint8List bytes, String ext})> images = const [],
    List<String> imageUrls = const [],
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return (productId: null, error: 'Please sign in to post a product.');
    }

    try {
      final attrs = <String, dynamic>{
        'price_type': isPriceOnCall ? 'on_call' : 'fixed',
      };
      if (condition != null && condition.trim().isNotEmpty) {
        attrs['Condition'] = condition.trim();
      }
      if (brandOrMaterial != null && brandOrMaterial.trim().isNotEmpty) {
        attrs['Brand'] = brandOrMaterial.trim();
      }

      final inserted = await _client
          .from('products')
          .insert({
            'shopper_id': user.id,
            'category_id': categoryId,
            'name': name.trim(),
            'description': description.trim(),
            'price': isPriceOnCall ? 0.0 : price,
            'stock': stock,
            'location': location.trim(),
            'is_available': true,
            'approval_status': 'pending',
            'attributes': attrs,
            if (contactPhone != null && contactPhone.trim().isNotEmpty)
              'contact_phone': contactPhone.trim(),
          })
          .select('id')
          .single();

      final productId = inserted['id']?.toString();
      if (productId == null || productId.isEmpty) {
        return (
          productId: null,
          error: 'Product created but ID was not returned.'
        );
      }

      final finalUrls = <String>[...imageUrls.where((u) => u.trim().isNotEmpty)];

      for (var i = 0; i < images.length; i++) {
        final img = images[i];
        final cleanExt = img.ext.toLowerCase().replaceAll('.', '');
        final ext = cleanExt.isEmpty ? 'jpg' : cleanExt;
        final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
        final path =
            '$productId/${DateTime.now().millisecondsSinceEpoch}_$i.$ext';
        await _client.storage.from('products').uploadBinary(
              path,
              img.bytes,
              fileOptions: FileOptions(contentType: mime, upsert: true),
            );
        final publicUrl = _client.storage.from('products').getPublicUrl(path);
        finalUrls.add(publicUrl);
      }

      if (finalUrls.isNotEmpty) {
        await _client.from('product_images').insert([
          for (var i = 0; i < finalUrls.length; i++)
            {
              'product_id': productId,
              'url': finalUrls[i],
              'is_primary': i == 0,
              'sort_order': i,
            },
        ]);
      }

      _cachedAllProducts = null;
      return (productId: productId, error: null);
    } on StorageException catch (e) {
      return (productId: null, error: 'Image upload failed: ${e.message}');
    } on PostgrestException catch (e) {
      return (productId: null, error: e.message);
    } catch (e) {
      debugPrint('Error creating product: $e');
      return (
        productId: null,
        error: 'Unable to post product right now. Please try again.'
      );
    }
  }

  Future<String?> toggleProductAvailability(
    String productId,
    bool isAvailable,
  ) async {
    try {
      await _client
          .from('products')
          .update({'is_available': isAvailable}).eq('id', productId);
      _cachedAllProducts = null;
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return 'Unable to update listing availability.';
    }
  }

  Future<String?> deleteProductListing(String productId) async {
    try {
      await _client.from('products').delete().eq('id', productId);
      _cachedAllProducts = null;
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return 'Unable to delete listing right now.';
    }
  }

  /// Fetch orders placed for the current seller.
  Future<List<OrderModel>> getSellerOrders() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];
    try {
      final response = await _client.from('orders').select('''
        id, product_id, buyer_id, shopper_id, amount, shipping_fee, status,
        notes, created_at, updated_at,
        products (
          name,
          product_images (url)
        ),
        buyer:profiles!orders_buyer_id_fkey (
          full_name
        )
      ''').eq('shopper_id', user.id).order('created_at', ascending: false);

      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => OrderModel.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching seller orders: $e');
      throw _buildLoadException('seller orders', e);
    }
  }

  Future<String?> updateOrderStatus(String orderId, String status) async {
    try {
      await _client
          .from('orders')
          .update({'status': status}).eq('id', orderId);
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return 'Unable to update order status.';
    }
  }

  /// Fetch specific products by IDs (for Saved / Favorites screen).
  Future<List<ProductModel>> getProductsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    try {
      final response = await _withNetworkRetry(() async {
        return await _client
            .from('products')
            .select(_productSelectColumns)
            .inFilter('id', ids);
      });
      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => ProductModel.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching saved products: $e');
      throw _buildLoadException('saved products', e);
    }
  }

  /// Fetch all direct message conversations for the signed-in user.
  Future<List<ConversationSummaryModel>> getConversations() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];
    try {
      final response = await _client
          .from('messages')
          .select('*')
          .or('sender_id.eq.${user.id},recipient_id.eq.${user.id}')
          .order('created_at', ascending: false);

      final rows = (response as List<dynamic>)
          .map((e) => ChatMessageModel.fromJson(e))
          .toList();
      if (rows.isEmpty) return [];

      final convMap = <String, ({ChatMessageModel last, int unread})>{};
      for (final msg in rows) {
        final peerId =
            msg.senderId == user.id ? msg.recipientId : msg.senderId;
        if (!convMap.containsKey(peerId)) {
          convMap[peerId] = (
            last: msg,
            unread: (msg.recipientId == user.id && !msg.read) ? 1 : 0,
          );
        } else if (msg.recipientId == user.id && !msg.read) {
          final cur = convMap[peerId]!;
          convMap[peerId] = (last: cur.last, unread: cur.unread + 1);
        }
      }

      final peerIds = convMap.keys.toList();
      final profilesResp = await _client
          .from('profiles')
          .select('id, full_name, avatar_url')
          .inFilter('id', peerIds);

      final profileMap = <String, Map<String, dynamic>>{};
      for (final p in (profilesResp as List<dynamic>)) {
        final map = Map<String, dynamic>.from(p as Map);
        profileMap[map['id'].toString()] = map;
      }

      return convMap.entries.map((entry) {
        final p = profileMap[entry.key];
        return ConversationSummaryModel(
          peerId: entry.key,
          peerName: p?['full_name']?.toString() ?? 'KelalShop User',
          peerAvatarUrl: p?['avatar_url']?.toString(),
          lastMessage: entry.value.last.content,
          lastMessageAt: entry.value.last.createdAt,
          unreadCount: entry.value.unread,
          lastProductId: entry.value.last.productId,
        );
      }).toList();
    } catch (e) {
      debugPrint('Error fetching conversations: $e');
      throw _buildLoadException('messages', e);
    }
  }

  /// Fetch chronological chat messages with a specific user.
  Future<List<ChatMessageModel>> getMessages(String otherUserId) async {
    final user = _client.auth.currentUser;
    if (user == null) return [];
    try {
      final response = await _client
          .from('messages')
          .select('*')
          .or(
            'and(sender_id.eq.${user.id},recipient_id.eq.$otherUserId),and(sender_id.eq.$otherUserId,recipient_id.eq.${user.id})',
          )
          .order('created_at', ascending: true);

      return (response as List<dynamic>)
          .map((e) => ChatMessageModel.fromJson(e))
          .toList();
    } catch (e) {
      debugPrint('Error fetching chat messages: $e');
      throw _buildLoadException('chat messages', e);
    }
  }

  Future<ChatMessageModel?> sendMessage({
    required String recipientId,
    required String content,
    String? productId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null || content.trim().isEmpty) return null;
    try {
      final response = await _client
          .from('messages')
          .insert({
            'sender_id': user.id,
            'recipient_id': recipientId,
            'product_id': productId,
            'content': content.trim(),
            'read': false,
          })
          .select()
          .single();
      return ChatMessageModel.fromJson(response);
    } catch (e) {
      debugPrint('Error sending message: $e');
      return null;
    }
  }

  Future<void> markConversationRead(String otherUserId) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      await _client
          .from('messages')
          .update({'read': true})
          .eq('sender_id', otherUserId)
          .eq('recipient_id', user.id)
          .eq('read', false);
    } catch (e) {
      debugPrint('Error marking messages read: $e');
    }
  }
}
