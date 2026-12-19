import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/product_model.dart';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/auth_guard.dart';

class ProductCard extends StatefulWidget {
  final ProductModel product;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> with SingleTickerProviderStateMixin {
  late AnimationController _bounceController;
  late Animation<double> _scaleAnimation;
  bool _isAdded = false;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      lowerBound: 0.0,
      upperBound: 0.2,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.25).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _triggerAddToCart(CartProvider cart) async {
    if (!await requireSignIn(
      context,
      reason: 'Sign in or create an account to add items to your cart.',
    )) {
      return;
    }
    if (!mounted) return;
    HapticFeedback.lightImpact();
    cart.addItem(widget.product);

    await _bounceController.forward();
    if (mounted) {
      setState(() => _isAdded = true);
    }
    await _bounceController.reverse();

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.verifiedEmerald, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Added "${widget.product.name}" to cart',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          duration: const Duration(milliseconds: 1200),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.navy950,
        ),
      );

      Future.delayed(const Duration(milliseconds: 1600), () {
        if (mounted) {
          setState(() => _isAdded = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final cart = Provider.of<CartProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context);
    final isWishlisted = auth.isWishlisted(product.id);

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder, width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. 1:1 Square Image Container (Never Crop with contain fit)
            AspectRatio(
              aspectRatio: 1.0,
              child: Stack(
                children: [
                  // Clean white background with internal padding
                  Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    padding: const EdgeInsets.all(10.0),
                    child: product.primaryImageUrl != null &&
                            product.primaryImageUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: product.primaryImageUrl!,
                            fit: BoxFit.contain, // Never crop product photos
                            placeholder: (context, url) => Container(
                              color: const Color(0xFFF8FAFC),
                              child: const Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary500,
                                  ),
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: const Color(0xFFF8FAFC),
                              child: const Icon(
                                Icons.image_not_supported_outlined,
                                color: AppColors.navy500,
                                size: 28,
                              ),
                            ),
                          )
                        : Container(
                            color: const Color(0xFFF8FAFC),
                            child: const Icon(
                              Icons.image_outlined,
                              color: AppColors.navy500,
                              size: 28,
                            ),
                          ),
                  ),

                  // Top-Left: Verified Shopper Badge (only when actually verified)
                  if (product.isVerifiedShopper)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_user_rounded,
                              size: 12,
                              color: AppColors.verifiedEmerald,
                            ),
                            SizedBox(width: 3),
                            Text(
                              'Verified',
                              style: TextStyle(
                                color: AppColors.verifiedEmerald,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Top-Right: Wishlist Heart Button (Min 44x44px Touch Target)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () async {
                          if (!await requireSignIn(
                            context,
                            reason: 'Sign in or create an account to save favorites.',
                          )) {
                            return;
                          }
                          HapticFeedback.lightImpact();
                          auth.toggleWishlist(product.id);
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.95),
                              shape: BoxShape.circle,
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x12000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              isWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              size: 17,
                              color: isWishlisted ? const Color(0xFFEF4444) : AppColors.navy500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Product Meta Info & Price Block
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title: 2 lines max with ellipsis, 13px font weight 600
                  SizedBox(
                    height: 32,
                    child: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy950,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Price Row & Micro-bounce Cart Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Left: Price block
                      Expanded(
                        child: product.isPriceOnCall
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.priceOnCallBg,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: AppColors.priceOnCallBorder),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.phone_in_talk_rounded,
                                      size: 11,
                                      color: AppColors.priceOnCallText,
                                    ),
                                    SizedBox(width: 3),
                                    Flexible(
                                      child: Text(
                                        'Price on Call',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.priceOnCallText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    product.formattedPrice,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy950,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  if (product.originalPrice > product.price)
                                    Text(
                                      'Br ${product.originalPrice.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.navy500,
                                        decoration: TextDecoration.lineThrough,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                ],
                              ),
                      ),

                      // Right: Cart Icon Button with Bounce Animation (Min 44x44 Touch Target)
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _triggerAddToCart(cart),
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            child: ScaleTransition(
                              scale: _scaleAnimation,
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: _isAdded ? AppColors.verifiedEmerald : AppColors.primary50,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _isAdded
                                        ? AppColors.verifiedEmerald
                                        : AppColors.primary200,
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    _isAdded ? Icons.check_rounded : Icons.shopping_cart_outlined,
                                    size: 16,
                                    color: _isAdded ? Colors.white : AppColors.primary600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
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
  }
}
