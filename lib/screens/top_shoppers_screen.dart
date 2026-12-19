import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/shopper_model.dart';
import '../services/supabase_service.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_header.dart';
import '../widgets/kelal_menu_drawer.dart';
import '../widgets/floating_chat_btn.dart';
import '../widgets/state_views.dart';
import 'cart_screen.dart';
import 'auth/signup_screen.dart';
import 'contact_us_screen.dart';

class TopShoppersScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;

  const TopShoppersScreen({super.key, this.onNavigateTab});

  @override
  State<TopShoppersScreen> createState() => _TopShoppersScreenState();
}

class _TopShoppersScreenState extends State<TopShoppersScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late Future<List<ShopperModel>> _shoppersFuture;

  @override
  void initState() {
    super.initState();
    _shoppersFuture = _supabaseService.getShoppers();
  }

  void _refreshShoppers() {
    setState(() {
      _shoppersFuture = _supabaseService.getShoppers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      appBar: AppHeader(
        onBookmarkTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${auth.wishlistProductIds.length} items in wishlist'),
              duration: const Duration(seconds: 1),
            ),
          );
        },
        onCartTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CartScreen()),
          );
        },
        onSearchTap: () {},
        onMenuTap: () {
          _scaffoldKey.currentState?.openEndDrawer();
        },
      ),
      endDrawer: KelalMenuDrawer(
        onDiscoverProducts: () {
          Navigator.pop(context);
          Navigator.pop(context);
        },
        onTopShoppers: () {
          Navigator.pop(context);
        },
        onContactUs: () {
          Navigator.pop(context);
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
            onRefresh: () async => _refreshShoppers(),
            color: const Color(0xFFEAA335),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Sub-navigation quick links matching web banner
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        InkWell(
                          onTap: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              widget.onNavigateTab?.call(0);
                            }
                          },
                          child: const Row(
                            children: [
                              Icon(Icons.auto_awesome, color: Color(0xFFFDBA74), size: 14),
                              SizedBox(width: 4),
                              Text(
                                'Discover Products',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Row(
                          children: [
                            Icon(Icons.star_rounded, color: Color(0xFFEAA335), size: 16),
                            SizedBox(width: 4),
                            Text(
                              'Top Shoppers',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ContactUsScreen()),
                            );
                          },
                          child: const Row(
                            children: [
                              Icon(Icons.call_rounded, color: Color(0xFFE11D48), size: 14),
                              SizedBox(width: 4),
                              Text(
                                'Contact Us',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 2. Hero Header Section matching screenshot (Image 2)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Center(
                          child: Text(
                            'KELALSHOP PARTNERS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFEAA335),
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Center(
                          child: Text(
                            'Meet Our Verified Shoppers',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Center(
                          child: Text(
                            'Connect with trusted local importers holding stellar trust scores. Review their credentials, browse their categories of expertise, and place requests seamlessly.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF64748B),
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 3. 2-Column Responsive Shopper Grid matching screenshot (Image 2)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: FutureBuilder<List<ShopperModel>>(
                      future: _shoppersFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const InlineLoading(label: 'Loading shoppers…');
                        }

                        if (snapshot.hasError) {
                          return AppErrorState(
                            message: snapshot.error.toString(),
                            onRetry: _refreshShoppers,
                          );
                        }

                        final shoppers = snapshot.data ?? [];
                        if (shoppers.isEmpty) {
                          return const AppEmptyState(
                            icon: Icons.storefront_outlined,
                            title: 'No top shoppers yet',
                            message:
                                'Verified importers marked as top shoppers will appear here.',
                          );
                        }

                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: shoppers.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 12,
                            mainAxisExtent: 236,
                          ),
                          itemBuilder: (context, index) {
                            return _ShopperCard(shopper: shoppers[index]);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Floating Golden AI Chat Button
          const Positioned(
            right: 16,
            bottom: 20,
            child: FloatingChatButton(),
          ),
        ],
      ),
    );
  }
}

class _ShopperCard extends StatelessWidget {
  final ShopperModel shopper;

  const _ShopperCard({required this.shopper});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Amber Accent Stripe
            Container(
              height: 3,
              width: double.infinity,
              color: const Color(0xFFEAA335),
            ),

            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: Avatar & Trust Score pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Navy avatar circle with white initials
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: const Color(0xFF1A1F36),
                        child: Text(
                          shopper.initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      // Trust score indicator
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFEAA335), size: 14),
                              const SizedBox(width: 2),
                              Text(
                                shopper.trustScore.replaceAll('★', '').trim(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFEAA335),
                                ),
                              ),
                            ],
                          ),
                          const Text(
                            'TRUST SCORE',
                            style: TextStyle(
                              fontSize: 7.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF94A3B8),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Shopper Store Name / Business Name + Verified Checkmark
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          shopper.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.verified,
                        color: Color(0xFF3B82F6),
                        size: 13,
                      ),
                    ],
                  ),

                  if (shopper.businessName != null &&
                      shopper.businessName!.isNotEmpty &&
                      shopper.businessName != shopper.fullName)
                    Padding(
                      padding: const EdgeInsets.only(top: 1.0),
                      child: Text(
                        shopper.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),

                  const SizedBox(height: 4),

                  // Shopper Bio
                  Text(
                    shopper.bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF64748B),
                      height: 1.25,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Delivery / Successful Orders badge pill (Flexible to prevent any overflow)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_shipping_outlined,
                          size: 11,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            shopper.deliveryInfo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // Bottom row: View Importer Profile ->
            InkWell(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Opening ${shopper.displayName}\'s importer profile...'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'View Profile',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 12,
                      color: Color(0xFF94A3B8),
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
