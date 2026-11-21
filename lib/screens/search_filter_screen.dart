import 'package:flutter/material.dart';
import '../constants/theme.dart';
import '../models/product_model.dart';
import '../services/supabase_service.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class SearchFilterScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;

  const SearchFilterScreen({super.key, this.onNavigateTab});

  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String? _selectedCategory;
  bool _onlyVerified = false;
  bool _onlyPriceOnCall = false;

  late Future<List<ProductModel>> _productsFuture;

  final List<Map<String, String>> _categories = [
    {'name': 'All', 'slug': ''},
    {'name': 'Electronics', 'slug': 'electronics'},
    {'name': 'Fashion', 'slug': 'fashion'},
    {'name': 'Beauty', 'slug': 'beauty'},
    {'name': 'Home', 'slug': 'home-living'},
    {'name': 'Cars', 'slug': 'vehicles'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _fetchProducts() {
    setState(() {
      _productsFuture = _supabaseService.getProducts(
        categoryId: _selectedCategory != null && _selectedCategory!.isNotEmpty
            ? _selectedCategory
            : null,
        searchQuery: _searchQuery.isNotEmpty ? _searchQuery : null,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screenCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Search & Filter',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.navy950,
          ),
        ),
      ),
      body: Column(
        children: [
          // 1. Search Bar Container
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.screenCanvas,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: AppColors.navy500, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(fontSize: 14, color: AppColors.navy950),
                      decoration: const InputDecoration(
                        hintText: 'Search products, electronics, shoes...',
                        hintStyle: TextStyle(fontSize: 13, color: AppColors.navy500),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      onChanged: (val) {
                        _searchQuery = val.trim();
                        _fetchProducts();
                      },
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        _searchQuery = '';
                        _fetchProducts();
                      },
                      child: const Icon(Icons.close_rounded, size: 18, color: AppColors.navy500),
                    ),
                ],
              ),
            ),
          ),

          // 2. Category Chips Row
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 36,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final isSelected = (_selectedCategory == cat['slug']) ||
                      (_selectedCategory == null && cat['slug'] == '');

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedCategory = cat['slug'] == '' ? null : cat['slug'];
                      });
                      _fetchProducts();
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary50 : AppColors.screenCanvas,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isSelected ? AppColors.primary500 : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Text(
                        cat['name']!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected ? AppColors.primary600 : AppColors.navy900,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 3. Quick Filter Toggles (Verified Shopper & Price on Call)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
            ),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('🛡️ Verified Shoppers Only', style: TextStyle(fontSize: 11)),
                  selected: _onlyVerified,
                  selectedColor: AppColors.verifiedEmeraldBg,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _onlyVerified ? AppColors.verifiedEmerald : AppColors.navy950,
                  ),
                  side: BorderSide(
                    color: _onlyVerified ? AppColors.verifiedEmerald : const Color(0xFFE2E8F0),
                  ),
                  onSelected: (val) {
                    setState(() => _onlyVerified = val);
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('📞 Price on Call', style: TextStyle(fontSize: 11)),
                  selected: _onlyPriceOnCall,
                  selectedColor: AppColors.priceOnCallBg,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _onlyPriceOnCall ? AppColors.priceOnCallText : AppColors.navy950,
                  ),
                  side: BorderSide(
                    color: _onlyPriceOnCall ? AppColors.priceOnCallBorder : const Color(0xFFE2E8F0),
                  ),
                  onSelected: (val) {
                    setState(() => _onlyPriceOnCall = val);
                  },
                ),
              ],
            ),
          ),

          // 4. Results Grid
          Expanded(
            child: FutureBuilder<List<ProductModel>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primary500));
                }

                var list = snapshot.data ?? [];
                if (_onlyVerified) {
                  list = list.where((p) => p.isVerifiedShopper).toList();
                }
                if (_onlyPriceOnCall) {
                  list = list.where((p) => p.isPriceOnCall).toList();
                }

                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.search_off_rounded, size: 48, color: AppColors.navy500),
                          const SizedBox(height: 12),
                          const Text(
                            'No items match your query or filters.',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                                _selectedCategory = null;
                                _onlyVerified = false;
                                _onlyPriceOnCall = false;
                              });
                              _fetchProducts();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary500,
                              foregroundColor: Colors.white,
                              elevation: 0,
                            ),
                            child: const Text('Reset All Filters'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.60,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final product = list[index];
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
