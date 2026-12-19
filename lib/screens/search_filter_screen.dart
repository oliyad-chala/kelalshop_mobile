import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/theme.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/supabase_service.dart';
import '../widgets/product_card.dart';
import '../widgets/state_views.dart';
import 'product_detail_screen.dart';

class SearchFilterScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;
  final String title;
  final String? initialCategoryId;

  const SearchFilterScreen({
    super.key,
    this.onNavigateTab,
    this.title = 'Search & Filter',
    this.initialCategoryId,
  });

  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String? _selectedCategoryId;
  bool _onlyVerified = false;
  bool _onlyPriceOnCall = false;

  late Future<List<ProductModel>> _productsFuture;
  late Future<List<CategoryModel>> _categoriesFuture;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
    _categoriesFuture = _supabaseService.getCategories();
    _fetchProducts();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _fetchProducts() {
    setState(() {
      _productsFuture = _supabaseService.getProducts(
        categoryId: _selectedCategoryId,
        searchQuery: _searchQuery.isNotEmpty ? _searchQuery : null,
      );
    });
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _searchQuery = val.trim();
      _fetchProducts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screenCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.navy950,
          ),
        ),
      ),
      body: Column(
        children: [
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
                      onChanged: _onSearchChanged,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) {
                        _searchQuery = _searchController.text.trim();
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

          // Categories from Supabase (UUID filter)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 12),
            child: FutureBuilder<List<CategoryModel>>(
              future: _categoriesFuture,
              builder: (context, snapshot) {
                final cats = snapshot.data ?? [];
                final chips = <Map<String, String?>>[
                  {'name': 'All', 'id': null},
                  ...cats.map((c) => {'name': c.name, 'id': c.id}),
                ];

                return SizedBox(
                  height: 36,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: chips.length,
                    itemBuilder: (context, index) {
                      final cat = chips[index];
                      final id = cat['id'];
                      final isSelected = _selectedCategoryId == id;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedCategoryId = id;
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
                            cat['name'] ?? '',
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
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
            ),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Verified Shoppers', style: TextStyle(fontSize: 11)),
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
                  label: const Text('Price on Call', style: TextStyle(fontSize: 11)),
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

          Expanded(
            child: FutureBuilder<List<ProductModel>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const ProductGridSkeleton(itemCount: 4);
                }

                if (snapshot.hasError) {
                  return AppErrorState(
                    message: snapshot.error.toString(),
                    onRetry: _fetchProducts,
                  );
                }

                var list = snapshot.data ?? [];
                if (_onlyVerified) {
                  list = list.where((p) => p.isVerifiedShopper).toList();
                }
                if (_onlyPriceOnCall) {
                  list = list.where((p) => p.isPriceOnCall).toList();
                }

                if (list.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No matching products',
                    message: 'Try a different search term or clear your filters.',
                    actionLabel: 'Reset filters',
                    onAction: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _selectedCategoryId = null;
                        _onlyVerified = false;
                        _onlyPriceOnCall = false;
                      });
                      _fetchProducts();
                    },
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
