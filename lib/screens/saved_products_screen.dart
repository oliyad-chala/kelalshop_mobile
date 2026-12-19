import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';
import '../widgets/product_card.dart';
import '../widgets/state_views.dart';
import 'product_detail_screen.dart';

class SavedProductsScreen extends StatefulWidget {
  final VoidCallback? onBrowseTap;

  const SavedProductsScreen({super.key, this.onBrowseTap});

  @override
  State<SavedProductsScreen> createState() => _SavedProductsScreenState();
}

class _SavedProductsScreenState extends State<SavedProductsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  Future<List<ProductModel>>? _savedFuture;
  String _loadedSignature = '';

  void _ensureFuture(Set<String> ids) {
    final sorted = ids.toList()..sort();
    final sig = sorted.join(',');
    if (_savedFuture == null || sig != _loadedSignature) {
      _loadedSignature = sig;
      _savedFuture = _supabaseService.getProductsByIds(sorted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final ids = auth.wishlistProductIds;
    _ensureFuture(ids);

    return Scaffold(
      backgroundColor: AppColors.screenCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          ids.isEmpty ? 'Saved Items' : 'Saved Items (${ids.length})',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.navy950,
          ),
        ),
      ),
      body: ids.isEmpty
          ? AppEmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'No saved items yet',
              message:
                  'Tap the heart icon on any product to save it here for later.',
              actionLabel: widget.onBrowseTap != null ? 'Browse Products' : null,
              onAction: widget.onBrowseTap,
            )
          : FutureBuilder<List<ProductModel>>(
              future: _savedFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SingleChildScrollView(
                    padding: EdgeInsets.only(top: 16),
                    child: ProductGridSkeleton(itemCount: 4),
                  );
                }

                if (snapshot.hasError) {
                  return AppErrorState(
                    message: snapshot.error.toString(),
                    onRetry: () {
                      setState(() {
                        _loadedSignature = '';
                      });
                    },
                  );
                }

                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: 'No saved items found',
                    message: 'Your saved items will appear here.',
                    actionLabel:
                        widget.onBrowseTap != null ? 'Browse Products' : null,
                    onAction: widget.onBrowseTap,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() {
                      _loadedSignature = '';
                    });
                  },
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.60,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final product = items[index];
                      return ProductCard(
                        product: product,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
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
    );
  }
}
