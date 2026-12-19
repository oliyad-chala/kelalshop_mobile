import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';
import '../widgets/state_views.dart';
import 'post_product_screen.dart';
import 'product_detail_screen.dart';

class SellerHubScreen extends StatefulWidget {
  const SellerHubScreen({super.key});

  @override
  State<SellerHubScreen> createState() => _SellerHubScreenState();
}

class _SellerHubScreenState extends State<SellerHubScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseService _supabaseService = SupabaseService();
  late TabController _tabController;

  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _sellerProfile;
  List<ProductModel> _listings = [];
  List<OrderModel> _orders = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSellerData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSellerData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _supabaseService.getMySellerProfile(),
        _supabaseService.getMyProductListings(),
        _supabaseService.getSellerOrders(),
      ]);

      if (!mounted) return;
      setState(() {
        _sellerProfile = results[0] as Map<String, dynamic>?;
        _listings = results[1] as List<ProductModel>;
        _orders = results[2] as List<OrderModel>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openPostProduct() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PostProductScreen()),
    );
    if (created == true) {
      _loadSellerData();
    }
  }

  Future<void> _openApplySellerDialog() async {
    final businessCtrl = TextEditingController();
    final bioCtrl = TextEditingController();
    final daysCtrl = TextEditingController(text: '7');
    var saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Activate Seller / Shopper Profile',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy950,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tell buyers your store name and how fast you deliver.',
                style: TextStyle(fontSize: 13, color: AppColors.navy500),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: businessCtrl,
                decoration: const InputDecoration(
                  labelText: 'Business / Store Name *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bioCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Specialty / Bio *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: daysCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Estimated Delivery (Days)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (businessCtrl.text.trim().isEmpty ||
                              bioCtrl.text.trim().isEmpty) {
                            return;
                          }
                          setModalState(() => saving = true);
                          final err = await _supabaseService.applyAsSeller(
                            businessName: businessCtrl.text,
                            bio: bioCtrl.text,
                            deliveryTimeDays:
                                int.tryParse(daysCtrl.text.trim()) ?? 7,
                          );
                          if (!ctx.mounted) return;
                          setModalState(() => saving = false);
                          if (err != null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(err)),
                            );
                          } else {
                            Navigator.pop(ctx);
                            _loadSellerData();
                          }
                        },
                  child: Text(
                    saving ? 'Submitting...' : 'Save Seller Profile',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleAvailability(ProductModel product, bool nextValue) async {
    final err = await _supabaseService.toggleProductAvailability(
      product.id,
      nextValue,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      _loadSellerData();
    }
  }

  Future<void> _deleteListing(ProductModel product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Listing?'),
        content: Text('Remove "${product.name}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final err = await _supabaseService.deleteProductListing(product.id);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      _loadSellerData();
    }
  }

  Future<void> _updateOrderStatus(OrderModel order, String nextStatus) async {
    final err = await _supabaseService.updateOrderStatus(order.id, nextStatus);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order marked as $nextStatus')),
      );
      _loadSellerData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;
    final verification =
        _sellerProfile?['verification_status']?.toString() ?? 'none';
    final businessName =
        _sellerProfile?['business_name']?.toString().trim().isNotEmpty == true
            ? _sellerProfile!['business_name'].toString().trim()
            : (user?.fullName ?? 'Seller Hub');

    return Scaffold(
      backgroundColor: AppColors.screenCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Seller Hub & Listings',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.navy950,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadSellerData,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openPostProduct,
        backgroundColor: AppColors.primary500,
        foregroundColor: AppColors.navy950,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Post Product',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: _isLoading
          ? const InlineLoading(label: 'Loading your Seller Hub…')
          : _error != null
              ? AppErrorState(message: _error!, onRetry: _loadSellerData)
              : Column(
                  children: [
                    // Seller Summary Header
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: KelalColors.navyGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  businessName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              _buildVerificationChip(verification),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _StatBadge(
                                label: 'Listings',
                                value: '${_listings.length}',
                              ),
                              const SizedBox(width: 12),
                              _StatBadge(
                                label: 'Orders',
                                value: '${_orders.length}',
                              ),
                              const SizedBox(width: 12),
                              _StatBadge(
                                label: 'Trust Score',
                                value: '${user?.trustScore ?? 0}',
                              ),
                            ],
                          ),
                          if (_sellerProfile == null) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _openApplySellerDialog,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary500,
                                  side: const BorderSide(
                                    color: AppColors.primary500,
                                  ),
                                ),
                                icon: const Icon(Icons.verified_user_outlined, size: 18),
                                label: const Text(
                                  'Setup Shopper / Store Profile',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Tabs
                    Container(
                      color: Colors.white,
                      child: TabBar(
                        controller: _tabController,
                        labelColor: AppColors.navy950,
                        unselectedLabelColor: AppColors.navy500,
                        indicatorColor: AppColors.primary500,
                        labelStyle: const TextStyle(fontWeight: FontWeight.w800),
                        tabs: [
                          Tab(text: 'My Listings (${_listings.length})'),
                          Tab(text: 'Incoming Orders (${_orders.length})'),
                        ],
                      ),
                    ),

                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildListingsTab(),
                          _buildOrdersTab(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildVerificationChip(String status) {
    final isVerified = status == 'verified';
    final isPending = status == 'pending';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isVerified
            ? AppColors.verifiedEmeraldBg
            : (isPending ? AppColors.primary50 : Colors.white12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isVerified
            ? 'Verified Seller'
            : (isPending ? 'Pending Verification' : 'New Seller'),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: isVerified
              ? AppColors.verifiedEmerald
              : (isPending ? AppColors.primary600 : Colors.white),
        ),
      ),
    );
  }

  Widget _buildListingsTab() {
    if (_listings.isEmpty) {
      return AppEmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'No products posted yet',
        message: 'Tap "Post Product" to list your first item for sale.',
        actionLabel: 'Post Product',
        onAction: _openPostProduct,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSellerData,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: _listings.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final product = _listings[index];
          final approval = (product.approvalStatus ?? 'pending').toLowerCase();
          final approvalColor = approval == 'approved'
              ? AppColors.verifiedEmerald
              : (approval == 'rejected'
                  ? AppColors.errorRed
                  : AppColors.primary600);
          final approvalBg = approval == 'approved'
              ? AppColors.verifiedEmeraldBg
              : (approval == 'rejected'
                  ? AppColors.errorRedBg
                  : AppColors.primary50);

          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProductDetailScreen(product: product),
                ),
              );
            },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.slate200),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 72,
                      height: 72,
                      color: AppColors.screenCanvas,
                      child: (product.primaryImageUrl != null &&
                              product.primaryImageUrl!.isNotEmpty)
                          ? CachedNetworkImage(
                              imageUrl: product.primaryImageUrl!,
                              fit: BoxFit.cover,
                            )
                          : const Icon(
                              Icons.image_outlined,
                              color: AppColors.navy500,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: AppColors.navy950,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: approvalBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                approval.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: approvalColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${product.formattedPrice} · Stock: ${product.stock}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              product.isAvailable ? 'Active' : 'Paused',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: product.isAvailable
                                    ? AppColors.verifiedEmerald
                                    : AppColors.navy500,
                              ),
                            ),
                            Transform.scale(
                              scale: 0.78,
                              child: Switch.adaptive(
                                activeTrackColor: AppColors.primary500,
                                value: product.isAvailable,
                                onChanged: (val) =>
                                    _toggleAvailability(product, val),
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppColors.errorRed,
                              ),
                              onPressed: () => _deleteListing(product),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrdersTab() {
    if (_orders.isEmpty) {
      return const AppEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'No incoming orders yet',
        message: 'Customer orders for your products will appear here.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSellerData,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: _orders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = _orders[index];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.slate200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        order.productName ?? 'Product Order',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.navy950,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary50,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        order.status.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Buyer: ${order.buyerName ?? "Customer"} · ${order.formattedTotal}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.navy900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  order.formattedDate,
                  style: const TextStyle(fontSize: 12, color: AppColors.navy500),
                ),
                if (order.status == 'pending' ||
                    order.status == 'accepted' ||
                    order.status == 'shipped') ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (order.status == 'pending')
                        OutlinedButton(
                          onPressed: () =>
                              _updateOrderStatus(order, 'accepted'),
                          child: const Text('Accept Order'),
                        ),
                      if (order.status == 'accepted')
                        OutlinedButton(
                          onPressed: () => _updateOrderStatus(order, 'shipped'),
                          child: const Text('Mark Shipped'),
                        ),
                      if (order.status == 'shipped')
                        ElevatedButton(
                          onPressed: () =>
                              _updateOrderStatus(order, 'delivered'),
                          child: const Text('Mark Delivered'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final String value;

  const _StatBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.navy200,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
