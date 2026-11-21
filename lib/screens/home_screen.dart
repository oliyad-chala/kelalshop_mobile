import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/product_model.dart';
import '../models/category_model.dart';
import '../models/flash_deal_model.dart';
import '../services/supabase_service.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_header.dart';
import '../widgets/hero_banner.dart';
import '../widgets/product_card.dart';
import '../widgets/floating_chat_btn.dart';
import '../widgets/kelal_menu_drawer.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart';
import 'auth/signup_screen.dart';
import 'top_shoppers_screen.dart';
import 'contact_us_screen.dart';

class HomeScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;

  const HomeScreen({super.key, this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late Future<List<ProductModel>> _productsFuture;
  late Future<List<CategoryModel>> _categoriesFuture;
  late Future<FlashDealModel?> _flashDealFuture;
  String? _selectedCategorySlug;

  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _loadData();
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _loadData() {
    _productsFuture = _supabaseService.getProducts();
    _categoriesFuture = _supabaseService.getCategories();
    _flashDealFuture = _supabaseService.getActiveFlashDeal();
  }

  void _refreshData() {
    setState(() {
      _productsFuture = _supabaseService.getProducts(
        categoryId: _selectedCategorySlug,
      );
      _categoriesFuture = _supabaseService.getCategories();
      _flashDealFuture = _supabaseService.getActiveFlashDeal();
    });
  }

  String _formatDuration(Duration d) {
    if (d.inSeconds <= 0) return '00:00:00';
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  IconData _getCategoryIcon(String slug) {
    switch (slug.toLowerCase()) {
      case 'electronics':
        return Icons.devices_rounded;
      case 'clothing':
      case 'fashion':
        return Icons.checkroom_rounded;
      case 'beauty':
        return Icons.auto_awesome_rounded;
      case 'home':
      case 'home-living':
        return Icons.home_rounded;
      case 'sports':
      case 'sports-outdoors':
        return Icons.sports_soccer_rounded;
      case 'books':
        return Icons.menu_book_rounded;
      case 'toys':
        return Icons.sports_esports_rounded;
      case 'food':
        return Icons.shopping_cart_rounded;
      case 'automotive':
      case 'vehicles':
      case 'cars':
        return Icons.directions_car_rounded;
      case 'other':
      default:
        return Icons.category_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    // Default categories matching exact database tables & slugs
    final defaultCategories = [
      {'name': 'All', 'slug': null, 'icon': Icons.apps_rounded},
      {'name': 'Electronics', 'slug': 'electronics', 'icon': Icons.devices_rounded},
      {'name': 'Clothing', 'slug': 'clothing', 'icon': Icons.checkroom_rounded},
      {'name': 'Beauty', 'slug': 'beauty', 'icon': Icons.auto_awesome_rounded},
      {'name': 'Home', 'slug': 'home', 'icon': Icons.home_rounded},
      {'name': 'Sports', 'slug': 'sports', 'icon': Icons.sports_soccer_rounded},
      {'name': 'Toys & Games', 'slug': 'toys', 'icon': Icons.sports_esports_rounded},
      {'name': 'Food & Grocery', 'slug': 'food', 'icon': Icons.shopping_cart_rounded},
      {'name': 'Automotive', 'slug': 'automotive', 'icon': Icons.directions_car_rounded},
      {'name': 'Books', 'slug': 'books', 'icon': Icons.menu_book_rounded},
      {'name': 'Other', 'slug': 'other', 'icon': Icons.category_rounded},
    ];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.screenCanvas,
      appBar: AppHeader(
        onBookmarkTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${auth.wishlistProductIds.length} items in wishlist'),
              duration: const Duration(seconds: 1),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        onCartTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CartScreen()),
          );
        },
        onSearchTap: () {
          showSearch(
            context: context,
            delegate: _ProductSearchDelegate(_supabaseService),
          );
        },
        onMenuTap: () {
          _scaffoldKey.currentState?.openEndDrawer();
        },
      ),
      endDrawer: KelalMenuDrawer(
        onCategorySelect: (slug) {
          setState(() => _selectedCategorySlug = slug);
          _refreshData();
        },
        onDiscoverProducts: () {
          setState(() => _selectedCategorySlug = null);
          _refreshData();
        },
        onTopShoppers: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TopShoppersScreen()),
          );
        },
        onContactUs: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ContactUsScreen()),
          );
        },
        onSellTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SignupScreen()),
          );
        },
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async => _refreshData(),
            color: AppColors.primary500,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),

                  // 1. Category Pills Carousel (Horizontal Swipeable Row)
                  FutureBuilder<List<CategoryModel>>(
                    future: _categoriesFuture,
                    builder: (context, snapshot) {
                      final serverCategories = snapshot.data ?? [];
                      final categoriesList = serverCategories.isNotEmpty
                          ? [
                              {'name': 'All', 'slug': null, 'icon': Icons.apps_rounded},
                              ...serverCategories.map((c) => {
                                    'name': c.name,
                                    'slug': c.slug,
                                    'icon': _getCategoryIcon(c.slug),
                                  }),
                            ]
                          : defaultCategories;

                      return SizedBox(
                        height: 44,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: categoriesList.length,
                          itemBuilder: (context, index) {
                            final item = categoriesList[index];
                            final slug = item['slug'] as String?;
                            final name = item['name'] as String;
                            final icon = item['icon'] as IconData;
                            final isSelected = _selectedCategorySlug == slug;

                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedCategorySlug = isSelected ? null : slug;
                                });
                                _refreshData();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected ? AppColors.primary50 : Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: isSelected ? AppColors.primary500 : const Color(0xFFF1F5F9),
                                    width: isSelected ? 1.5 : 1.0,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x08000000),
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      icon,
                                      size: 16,
                                      color: isSelected ? AppColors.primary600 : AppColors.navy500,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      name,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                        color: isSelected ? AppColors.primary600 : AppColors.navy900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 12),

                  // 2. High-Energy Flash Deals Banner (Only rendered if admin enabled an active deal in Supabase)
                  FutureBuilder<FlashDealModel?>(
                    future: _flashDealFuture,
                    builder: (context, snapshot) {
                      final deal = snapshot.data;
                      if (deal == null || !deal.isCurrentlyActive) {
                        return const SizedBox.shrink();
                      }

                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFF59E0B), // Primary Amber
                                Color(0xFFD97706), // Pressed Amber
                                Color(0xFFB45309), // Warm Gold Amber
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33F59E0B),
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.25),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.bolt_rounded,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'FLASH DEALS',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Live Countdown Timer Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.navy950.withValues(alpha: 0.8),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.access_time_filled_rounded,
                                          size: 12,
                                          color: AppColors.primary500,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          'Ends in ${_formatDuration(deal.remainingDuration)}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Save up to ${deal.discountPercent}% on verified imports directly in Addis Ababa',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // 3. Hero Banner (Global Import & Importers CTA)
                  HeroBanner(
                    onDiscoverTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Browsing verified imported products'),
                          duration: Duration(seconds: 1),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    onFindImporterTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const TopShoppersScreen()),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  // 4. Discover Products Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Discover Products',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy950,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Direct from verified shoppers & importers',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.navy500,
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: () {
                            setState(() => _selectedCategorySlug = null);
                            _refreshData();
                          },
                          child: const Text(
                            'View all →',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 5. Product Grid (2 Columns, Infinite Scroll)
                  FutureBuilder<List<ProductModel>>(
                    future: _productsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.all(40.0),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary500,
                            ),
                          ),
                        );
                      }

                      final products = snapshot.data ?? [];

                      if (products.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(40.0),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.search_off_rounded,
                                  size: 48,
                                  color: AppColors.navy500,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No products found in this category.',
                                  style: TextStyle(
                                    color: AppColors.navy500,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: () {
                                    setState(() => _selectedCategorySlug = null);
                                    _refreshData();
                                  },
                                  child: const Text(
                                    'Clear Filters',
                                    style: TextStyle(
                                      color: AppColors.primary600,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.60,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final product = products[index];
                            return ProductCard(
                              product: product,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        ProductDetailScreen(product: product),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Floating AI Support Chat Button
          const Positioned(
            bottom: 24,
            right: 18,
            child: FloatingChatButton(),
          ),
        ],
      ),
    );
  }
}

// In-app Search Delegate
class _ProductSearchDelegate extends SearchDelegate {
  final SupabaseService supabaseService;

  _ProductSearchDelegate(this.supabaseService);

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear_rounded),
          onPressed: () => query = '',
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return FutureBuilder<List<ProductModel>>(
      future: supabaseService.getProducts(searchQuery: query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary500),
          );
        }

        final results = snapshot.data ?? [];
        if (results.isEmpty) {
          return const Center(
            child: Text(
              'No matching products found.',
              style: TextStyle(color: AppColors.navy500),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.60,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final product = results[index];
              return ProductCard(
                product: product,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProductDetailScreen(product: product),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return Container();
  }
}
