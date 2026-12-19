import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import '../constants/theme.dart';
import '../models/product_model.dart';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';
import '../utils/auth_guard.dart';
import '../widgets/product_card.dart';
import '../widgets/seller_contact_sheet.dart';
import 'top_shoppers_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  late Future<SimilarProductsResult> _similarProductsFuture;
  int _selectedImageIndex = 0;
  bool _isDescriptionExpanded = false;

  @override
  void initState() {
    super.initState();
    _similarProductsFuture = _supabaseService.getSimilarProducts(
      productId: widget.product.id,
      categoryId: widget.product.categoryId,
      shopperId: widget.product.shopperId,
    );
  }

  void _openImageLightbox(List<String> images, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => _ImageLightboxViewer(
          images: images,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  void _showShareOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 14,
          bottom: MediaQuery.of(context).padding.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Share Product',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.navy950,
              ),
            ),
            const SizedBox(height: 14),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F2FE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send_rounded, color: Color(0xFF0088CC), size: 20),
              ),
              title: const Text('Telegram', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                Clipboard.setData(ClipboardData(
                  text: 'Check out ${widget.product.name} on KelalShop: https://kelalshop.et/products/${widget.product.id}',
                ));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Link copied for Telegram sharing')),
                );
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF16A34A), size: 20),
              ),
              title: const Text('WhatsApp', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                Clipboard.setData(ClipboardData(
                  text: 'Check out ${widget.product.name} on KelalShop: https://kelalshop.et/products/${widget.product.id}',
                ));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Link copied for WhatsApp sharing')),
                );
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.link_rounded, color: AppColors.navy900, size: 20),
              ),
              title: const Text('Copy Product Link', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                Clipboard.setData(ClipboardData(
                  text: 'https://kelalshop.et/products/${widget.product.id}',
                ));
                HapticFeedback.lightImpact();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Product link copied to clipboard')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final cart = Provider.of<CartProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context);
    final isWishlisted = auth.isWishlisted(product.id);

    final List<String> allImages = product.images.isNotEmpty
        ? List<String>.from(product.images)
        : (product.primaryImageUrl != null ? [product.primaryImageUrl!] : <String>[]);

    return Scaffold(
      backgroundColor: AppColors.screenCanvas,
      extendBodyBehindAppBar: true,
      // 1. Top Bar: Floating Translucent Back, Share, Wishlist Buttons (44x44px touch targets)
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.arrow_back_rounded, color: AppColors.navy950, size: 20),
                ),
              ),
            ),
          ),
        ),
        actions: [
          // Wishlist Heart Button
          Center(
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
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    isWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: isWishlisted ? const Color(0xFFEF4444) : AppColors.navy950,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Share Button
          Center(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: _showShareOptions,
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.share_outlined, color: AppColors.navy950, size: 20),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 2. Photo Gallery: Horizontal Pager + Page Dots + Tap to Lightbox
            Stack(
              alignment: Alignment.bottomCenter,
              children: [
                GestureDetector(
                  onTap: () {
                    if (allImages.isNotEmpty) {
                      _openImageLightbox(allImages, _selectedImageIndex);
                    }
                  },
                  child: Container(
                    height: 360,
                    width: double.infinity,
                    color: Colors.white,
                    child: allImages.isNotEmpty
                        ? PageView.builder(
                            itemCount: allImages.length,
                            onPageChanged: (index) {
                              setState(() => _selectedImageIndex = index);
                            },
                            itemBuilder: (context, index) {
                              return Hero(
                                tag: 'product-img-${product.id}-$index',
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
                                  child: CachedNetworkImage(
                                    imageUrl: allImages[index],
                                    fit: BoxFit.contain, // Never crop product images
                                    placeholder: (context, url) => const Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.primary500,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    errorWidget: (context, url, error) => const Icon(
                                      Icons.image_not_supported_outlined,
                                      size: 48,
                                      color: AppColors.navy500,
                                    ),
                                  ),
                                ),
                              );
                            },
                          )
                        : const Center(
                            child: Icon(
                              Icons.image_outlined,
                              size: 64,
                              color: AppColors.navy500,
                            ),
                          ),
                  ),
                ),

                // Dot Indicators (● ○ ○) & Gallery Counter
                if (allImages.isNotEmpty)
                  Positioned(
                    bottom: 14,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        allImages.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _selectedImageIndex == index ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: _selectedImageIndex == index
                                ? AppColors.primary500
                                : const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Tap to Zoom Hint
                Positioned(
                  bottom: 12,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.navy950.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_in_rounded, size: 12, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Pinch to Zoom',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // 3. Product Info Card
            Container(
              padding: const EdgeInsets.all(20.0),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 10,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status & Location Row
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: product.stock > 0
                              ? AppColors.verifiedEmeraldBg
                              : AppColors.primary50,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              product.stock > 0
                                  ? Icons.check_circle_rounded
                                  : Icons.schedule_rounded,
                              size: 13,
                              color: product.stock > 0
                                  ? AppColors.verifiedEmerald
                                  : AppColors.primary600,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              product.stock > 0
                                  ? 'In Stock (${product.stock})'
                                  : 'Available to Order',
                              style: TextStyle(
                                color: product.stock > 0
                                    ? AppColors.verifiedEmerald
                                    : AppColors.primary600,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (product.location != null &&
                          product.location!.trim().isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.slate100,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: AppColors.navy500,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                product.location!.trim(),
                                style: const TextStyle(
                                  color: AppColors.navy900,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Title: 20px Bold Navy 950
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy950,
                      height: 1.3,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Price Row
                  if (product.isPriceOnCall)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.priceOnCallBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.priceOnCallBorder),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.phone_in_talk_rounded, size: 16, color: AppColors.priceOnCallText),
                          SizedBox(width: 6),
                          Text(
                            'Price on Call (Negotiable)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.priceOnCallText,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 6,
                      children: [
                        Text(
                          product.formattedPrice.replaceFirst('Br', 'ETB'),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: AppColors.navy950,
                            letterSpacing: -0.5,
                          ),
                        ),
                        if (product.originalPrice > product.price) ...[
                          Text(
                            'ETB ${product.originalPrice.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.navy500,
                              decoration: TextDecoration.lineThrough,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: AppColors.errorRedBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '-${(((product.originalPrice - product.price) / product.originalPrice) * 100).round()}% OFF',
                              style: const TextStyle(
                                color: AppColors.errorRed,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),

                  const SizedBox(height: 20),

                  // 4. Shopper / Importer Card (Real DB Metadata)
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const TopShoppersScreen()),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.screenCanvas,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.primary100,
                            backgroundImage: (product.shopperAvatarUrl != null &&
                                    product.shopperAvatarUrl!.isNotEmpty)
                                ? CachedNetworkImageProvider(product.shopperAvatarUrl!)
                                : null,
                            child: (product.shopperAvatarUrl == null ||
                                    product.shopperAvatarUrl!.isEmpty)
                                ? Text(
                                    ((product.shopperBusinessName?.isNotEmpty == true
                                                ? product.shopperBusinessName!
                                                : product.shopperName) ??
                                            'S')[0]
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary600,
                                      fontSize: 16,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        (product.shopperBusinessName != null &&
                                                product.shopperBusinessName!.trim().isNotEmpty)
                                            ? product.shopperBusinessName!.trim()
                                            : (product.shopperName ?? 'Verified Importer'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: AppColors.navy950,
                                        ),
                                      ),
                                    ),
                                    if (product.isVerifiedShopper) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.verifiedEmeraldBg,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.shield_rounded, size: 10, color: AppColors.verifiedEmerald),
                                            SizedBox(width: 2),
                                            Text(
                                              'Verified Shopper',
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.verifiedEmerald,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 6,
                                  runSpacing: 2,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.star_rounded, size: 15, color: AppColors.primary500),
                                        const SizedBox(width: 3),
                                        Text(
                                          'Trust ${product.shopperTrustScore ?? 0}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.navy950,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (product.shopperDeliveryDays != null)
                                      Text(
                                        '· ${product.shopperDeliveryDays == 0 ? 'Same-day' : '${product.shopperDeliveryDays}d'} delivery',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.navy500,
                                        ),
                                      )
                                    else if ((product.shopperTotalOrders ?? 0) > 0)
                                      Text(
                                        '· ${product.shopperTotalOrders} orders',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.navy500,
                                        ),
                                      )
                                    else if (product.shopperBusinessName != null &&
                                        product.shopperBusinessName!.trim().isNotEmpty &&
                                        product.shopperName != null)
                                      Text(
                                        '· ${product.shopperName}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.navy500,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.navy500),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 5. Specifications Card (Real DB Attributes + Location & Availability)
                  const Text(
                    'Specifications',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy950,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildSpecificationsCard(product),

                  const SizedBox(height: 20),

                  // Description Section
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy950,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final desc = (product.description != null &&
                              product.description!.trim().isNotEmpty)
                          ? product.description!.trim()
                          : 'Imported item available through verified KelalShop importers.';
                      final canExpand = desc.length > 130 || desc.contains('\n');
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            desc,
                            maxLines: _isDescriptionExpanded ? null : 3,
                            overflow: _isDescriptionExpanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: AppColors.navy500,
                            ),
                          ),
                          if (canExpand)
                            GestureDetector(
                              onTap: () => setState(
                                () => _isDescriptionExpanded = !_isDescriptionExpanded,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 6.0),
                                child: Text(
                                  _isDescriptionExpanded ? 'Read less' : 'Read more',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            // 6. Similar Products Section
            _buildSimilarProductsSection(),
          ],
        ),
      ),

      // 6. Sticky Bottom Action Bar (Fixed 76px + Safe-Area Padding)
      bottomSheet: Container(
        height: 76 + MediaQuery.of(context).padding.bottom,
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 10,
          bottom: MediaQuery.of(context).padding.bottom + 10,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left: Price Display
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (product.isPriceOnCall)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.priceOnCallBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.priceOnCallBorder),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.phone_in_talk_rounded, size: 11, color: AppColors.priceOnCallText),
                          SizedBox(width: 3),
                          Text(
                            'Price on Call',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.priceOnCallText,
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    const Text(
                      'Total Price',
                      style: TextStyle(fontSize: 11, color: AppColors.navy500, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      product.formattedPrice.replaceFirst('Br', 'ETB'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.navy950,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Right: Two Quick Buttons (Add to Cart + Call / Show Contact)
            // Button 1: [ 🛒 Add to Cart ]
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () async {
                    if (!await requireSignIn(
                      context,
                      reason:
                          'Sign in or create an account to add items to your cart.',
                    )) {
                      return;
                    }
                    if (!context.mounted) return;
                    HapticFeedback.lightImpact();
                    cart.addItem(product);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Added ${product.name} to cart!'),
                        duration: const Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: AppColors.navy950,
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.primary50,
                    side: const BorderSide(color: AppColors.primary500, width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined, size: 16, color: AppColors.primary600),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Add to Cart',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: AppColors.primary600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Button 2: [ 📞 Show Contact / Call / Negotiate ] (Solid Amber)
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    await SellerContactSheet.show(context, product);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary500,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.phone_rounded, size: 16, color: Colors.white),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          product.isPriceOnCall ? 'Call / Negotiate' : 'Show Contact',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimilarProductsSection() {
    return FutureBuilder<SimilarProductsResult>(
      future: _similarProductsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Similar Products',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy950,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 278,
                  child: Shimmer.fromColors(
                    baseColor: AppColors.slate200,
                    highlightColor: AppColors.cardSurface,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: 3,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, _) => Container(
                        width: 166,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final result = snapshot.data;
        if (result == null || result.products.isEmpty) {
          return const SizedBox.shrink();
        }

        final title = result.hasSameCategoryMatches
            ? 'Similar Products'
            : 'You Might Also Like';
        final subtitle = result.hasSameCategoryMatches
            ? 'More items in this category'
            : 'More verified imports to explore';

        return Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy950,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.navy500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 278,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: result.products.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final item = result.products[index];
                    return SizedBox(
                      width: 166,
                      child: ProductCard(
                        product: item,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProductDetailScreen(product: item),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSpecificationsCard(ProductModel product) {
    final rows = <MapEntry<String, String>>[];
    const ignoredKeys = {'price_type', 'original_price'};

    if (product.attributes != null) {
      for (final entry in product.attributes!.entries) {
        final key = entry.key.trim();
        final val = entry.value?.toString().trim() ?? '';
        if (key.isEmpty ||
            val.isEmpty ||
            ignoredKeys.contains(key.toLowerCase())) {
          continue;
        }
        final formattedKey = key
            .replaceAll('_', ' ')
            .split(' ')
            .where((w) => w.isNotEmpty)
            .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' ');
        rows.add(MapEntry(formattedKey, val));
      }
    }

    if (product.location != null && product.location!.trim().isNotEmpty) {
      rows.add(MapEntry('Origin / Location', product.location!.trim()));
    }
    rows.add(
      MapEntry(
        'Availability',
        product.stock > 0 ? '${product.stock} in stock' : 'Order on request',
      ),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.screenCanvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 16, color: Color(0xFFE2E8F0)),
            _buildSpecRow(rows[i].key, rows[i].value),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecRow(String key, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          key,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.navy500,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.navy950,
            ),
          ),
        ),
      ],
    );
  }
}

// 7. Fullscreen Pinch-to-Zoom Lightbox Modal
class _ImageLightboxViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _ImageLightboxViewer({
    required this.images,
    required this.initialIndex,
  });

  @override
  State<_ImageLightboxViewer> createState() => _ImageLightboxViewerState();
}

class _ImageLightboxViewerState extends State<_ImageLightboxViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (idx) => setState(() => _currentIndex = idx),
            itemBuilder: (context, index) {
              return InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                child: Center(
                  child: CachedNetworkImage(
                    imageUrl: widget.images[index],
                    fit: BoxFit.contain,
                    placeholder: (context, url) => const CircularProgressIndicator(color: AppColors.primary500),
                    errorWidget: (context, url, error) => const Icon(Icons.broken_image_rounded, color: Colors.white, size: 48),
                  ),
                ),
              );
            },
          ),

          // Top Header (Close button & Image Counter)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${_currentIndex + 1} / ${widget.images.length}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
