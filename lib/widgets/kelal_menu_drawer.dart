import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/cart_screen.dart';

class KelalMenuDrawer extends StatelessWidget {
  final Function(String)? onCategorySelect;
  final VoidCallback? onDiscoverProducts;
  final VoidCallback? onTopShoppers;
  final VoidCallback? onContactUs;
  final VoidCallback? onSellTap;

  const KelalMenuDrawer({
    super.key,
    this.onCategorySelect,
    this.onDiscoverProducts,
    this.onTopShoppers,
    this.onContactUs,
    this.onSellTap,
  });

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final cart = Provider.of<CartProvider>(context);
    final width = MediaQuery.of(context).size.width;
    final drawerWidth = width < 600 ? width : 380.0;

    return Drawer(
      width: drawerWidth,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      child: SafeArea(
        child: Column(
          children: [
            // 1. Top Header Bar matching user screenshot
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  RichText(
                    text: const TextSpan(
                      children: [
                        TextSpan(
                          text: 'Kelal',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.navy900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        TextSpan(
                          text: 'Shop',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFEAA335),
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Wishlist Icon
                  IconButton(
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.all(6),
                    icon: const Icon(Icons.bookmark_border_rounded, color: AppColors.navy900, size: 23),
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${auth.wishlistProductIds.length} items in wishlist'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                  // Cart Icon with badge
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      IconButton(
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        padding: const EdgeInsets.all(6),
                        icon: const Icon(Icons.shopping_cart_outlined, color: AppColors.navy900, size: 23),
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CartScreen()),
                          );
                        },
                      ),
                      if (cart.totalItemCount > 0)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Color(0xFFEAA335),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${cart.totalItemCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // Search Icon
                  IconButton(
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.all(6),
                    icon: const Icon(Icons.search_rounded, color: AppColors.navy900, size: 23),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                  // Close 'X' Button
                  IconButton(
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.all(6),
                    icon: const Icon(Icons.close_rounded, color: AppColors.navy900, size: 24),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Scrollable Menu Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 2. Search Box with Amber End Button
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFEAA335),
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 14),
                          const Expanded(
                            child: TextField(
                              decoration: InputDecoration(
                                hintText: 'Search products...',
                                hintStyle: TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 13,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                          Container(
                            width: 48,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: Color(0xFFEAA335),
                              borderRadius: BorderRadius.horizontal(
                                right: Radius.circular(8),
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.search_rounded,
                                color: Color(0xFF1E293B),
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 3. Section Title: BROWSE CATEGORIES
                    const Text(
                      'BROWSE CATEGORIES',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF8F9CAE),
                        letterSpacing: 0.6,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // 2x2 Category Grid matching screenshot
                    Row(
                      children: [
                        Expanded(
                          child: _CategoryBox(
                            icon: Icons.desktop_windows_outlined,
                            label: 'Electronics & Tech',
                            onTap: () {
                              Navigator.pop(context);
                              onCategorySelect?.call('electronics');
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _CategoryBox(
                            icon: Icons.hub_outlined,
                            label: 'Fashion & Beauty',
                            onTap: () {
                              Navigator.pop(context);
                              onCategorySelect?.call('fashion');
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _CategoryBox(
                            icon: Icons.home_outlined,
                            label: 'Home & Living',
                            onTap: () {
                              Navigator.pop(context);
                              onCategorySelect?.call('home-living');
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _CategoryBox(
                            icon: Icons.warning_amber_rounded,
                            label: 'Vehicles & Parts',
                            onTap: () {
                              Navigator.pop(context);
                              onCategorySelect?.call('vehicles');
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                    const Divider(height: 1, color: AppColors.slate100),
                    const SizedBox(height: 16),

                    // 4. "★ Sell on KelalShop" Solid Navy Button
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        if (onSellTap != null) {
                          onSellTap!();
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Opening Seller / Importer Hub registration...'),
                            ),
                          );
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.navy900,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.navy900.withValues(alpha: 0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.star_rounded, color: AppColors.amber500, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Sell on KelalShop',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 5. Navigation Items List
                    _DrawerNavItem(
                      iconWidget: const Icon(
                        Icons.auto_awesome,
                        color: AppColors.amber400,
                        size: 20,
                      ),
                      label: 'Discover Products',
                      onTap: () {
                        Navigator.pop(context);
                        onDiscoverProducts?.call();
                      },
                    ),
                    _DrawerNavItem(
                      iconWidget: const Icon(
                        Icons.star_rounded,
                        color: AppColors.amber500,
                        size: 20,
                      ),
                      label: 'Top Shoppers',
                      onTap: () {
                        Navigator.pop(context);
                        onTopShoppers?.call();
                      },
                    ),
                    _DrawerNavItem(
                      iconWidget: const Icon(
                        Icons.call_rounded,
                        color: Color(0xFFE11D48),
                        size: 20,
                      ),
                      label: 'Contact Us',
                      onTap: () {
                        Navigator.pop(context);
                        onContactUs?.call();
                      },
                    ),

                    const SizedBox(height: 20),
                    const Divider(height: 1, color: AppColors.slate100),
                    const SizedBox(height: 16),

                    // 6. Auth Action Buttons Row
                    if (!auth.isAuthenticated)
                      Row(
                        children: [
                          // Sign Up (White Button with border)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SignupScreen(),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.slate200, width: 1.2),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Sign Up',
                                style: TextStyle(
                                  color: AppColors.navy900,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Sign In (Solid Amber Button)
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEAA335),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Sign In',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.slate50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: AppColors.amber500,
                              child: Text(
                                (auth.user?.fullName.isNotEmpty == true
                                        ? auth.user!.fullName[0]
                                        : 'U')
                                    .toUpperCase(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy950,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                auth.user?.fullName ?? 'Kelal User',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppColors.navy900,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.logout, color: AppColors.errorRed, size: 20),
                              onPressed: () {
                                Navigator.pop(context);
                                auth.logout();
                              },
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CategoryBox({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.slate200, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.amber600, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerNavItem extends StatelessWidget {
  final Widget iconWidget;
  final String label;
  final VoidCallback onTap;

  const _DrawerNavItem({
    required this.iconWidget,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            iconWidget,
            const SizedBox(width: 14),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.navy900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
