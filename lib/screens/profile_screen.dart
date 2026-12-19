import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/theme.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';
import '../widgets/floating_chat_btn.dart';
import 'order_history_screen.dart';
import 'seller_hub_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final ImagePicker _picker = ImagePicker();

  int _ordersCount = 0;
  int _reviewsCount = 0;
  bool _isUploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final stats = await _supabaseService.getMyAccountStats();
    if (!mounted) return;
    setState(() {
      _ordersCount = stats.ordersCount;
      _reviewsCount = stats.reviewsCount;
    });
  }

  Future<void> _pickAndUploadAvatar(AuthProvider auth) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(ctx).padding.bottom + 20,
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
              'Change Profile Photo',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.navy950,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a Photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
      );
      if (picked == null) return;

      setState(() => _isUploadingAvatar = true);
      final bytes = await picked.readAsBytes();
      final ext = picked.name.contains('.')
          ? picked.name.split('.').last.toLowerCase()
          : 'jpg';
      final error = await auth.uploadAvatar(bytes: bytes, fileExt: ext);
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ?? 'Profile photo updated!',
          ),
          backgroundColor:
              error != null ? AppColors.errorRed : AppColors.verifiedEmerald,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick photo: $e')),
      );
    }
  }

  Future<void> _openAccountSettings(AuthProvider auth) async {
    final user = auth.user;
    final nameCtrl = TextEditingController(text: user?.fullName ?? '');
    final phoneCtrl = TextEditingController(text: user?.phone ?? '');
    final locationCtrl = TextEditingController(text: user?.location ?? '');
    final messenger = ScaffoldMessenger.of(context);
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
                'Account Settings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy950,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: locationCtrl,
                decoration: const InputDecoration(
                  labelText: 'City / Location',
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
                          if (nameCtrl.text.trim().isEmpty) return;
                          setModalState(() => saving = true);
                          final err = await auth.updateProfile(
                            fullName: nameCtrl.text,
                            phone: phoneCtrl.text,
                            location: locationCtrl.text,
                          );
                          if (!ctx.mounted) return;
                          setModalState(() => saving = false);
                          if (err != null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(err),
                                backgroundColor: AppColors.errorRed,
                              ),
                            );
                          } else {
                            Navigator.pop(ctx);
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Account settings saved!'),
                                backgroundColor: AppColors.verifiedEmerald,
                              ),
                            );
                          }
                        },
                  child: Text(
                    saving ? 'Saving...' : 'Save Changes',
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

  Future<void> _openSavedAddresses(AuthProvider auth) async {
    final userId = auth.user?.id ?? 'guest';
    final prefsKey = 'kelal_saved_addresses_$userId';
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefsKey);
    List<Map<String, String>> addresses = [];
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      addresses = decoded
          .map((e) => Map<String, String>.from(e as Map))
          .toList();
    } else if (auth.user?.location != null &&
        auth.user!.location!.trim().isNotEmpty) {
      addresses = [
        {'label': 'Default', 'address': auth.user!.location!.trim()},
      ];
    }

    if (!mounted) return;
    final labelCtrl = TextEditingController();
    final addressCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Future<void> persist() async {
            await prefs.setString(prefsKey, jsonEncode(addresses));
            if (addresses.isNotEmpty) {
              await auth.updateProfile(location: addresses.first['address']);
            }
          }

          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.85,
            ),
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
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Saved Delivery Addresses',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy950,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (addresses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No saved addresses yet. Add your delivery address below.',
                        style: TextStyle(color: AppColors.navy500, fontSize: 13),
                      ),
                    )
                  else
                    for (var i = 0; i < addresses.length; i++)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: i == 0
                              ? AppColors.primary50
                              : AppColors.screenCanvas,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: i == 0
                                ? AppColors.primary500
                                : AppColors.slate200,
                          ),
                        ),
                        child: ListTile(
                          leading: Icon(
                            Icons.location_on_rounded,
                            color: i == 0
                                ? AppColors.primary600
                                : AppColors.navy500,
                          ),
                          title: Text(
                            addresses[i]['label'] ?? 'Address',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(addresses[i]['address'] ?? ''),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (i > 0)
                                TextButton(
                                  onPressed: () async {
                                    final item = addresses.removeAt(i);
                                    addresses.insert(0, item);
                                    await persist();
                                    setModalState(() {});
                                  },
                                  child: const Text('Default'),
                                ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.errorRed,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  addresses.removeAt(i);
                                  await persist();
                                  setModalState(() {});
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                  const Divider(height: 24),
                  const Text(
                    'Add New Address',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.navy950,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: labelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Label (e.g. Home, Office)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Delivery Address (e.g. Bole, Addis Ababa) *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (addressCtrl.text.trim().isEmpty) return;
                        addresses.insert(0, {
                          'label': labelCtrl.text.trim().isEmpty
                              ? 'Home'
                              : labelCtrl.text.trim(),
                          'address': addressCtrl.text.trim(),
                        });
                        labelCtrl.clear();
                        addressCtrl.clear();
                        await persist();
                        setModalState(() {});
                      },
                      child: const Text(
                        'Save Address',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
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

  Future<void> _openSecurityPassword(AuthProvider auth) async {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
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
                'Security & Password',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy950,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Update the password for ${auth.user?.email ?? "your account"}.',
                style: const TextStyle(fontSize: 13, color: AppColors.navy500),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New Password (min 6 characters) *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password *',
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
                          final p1 = passCtrl.text;
                          final p2 = confirmCtrl.text;
                          if (p1.length < 6) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Password must be at least 6 characters.',
                                ),
                              ),
                            );
                            return;
                          }
                          if (p1 != p2) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Passwords do not match.'),
                              ),
                            );
                            return;
                          }
                          setModalState(() => saving = true);
                          final err = await auth.changePassword(p1);
                          if (!ctx.mounted) return;
                          setModalState(() => saving = false);
                          if (err != null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(err),
                                backgroundColor: AppColors.errorRed,
                              ),
                            );
                          } else {
                            Navigator.pop(ctx);
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Password updated successfully!'),
                                backgroundColor: AppColors.verifiedEmerald,
                              ),
                            );
                          }
                        },
                  child: Text(
                    saving ? 'Updating...' : 'Update Password',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (auth.user?.email != null && auth.user!.email.isNotEmpty) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () async {
                      final err =
                          await auth.resetPassword(auth.user!.email);
                      if (!ctx.mounted) return;
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text(
                            err ?? 'Password reset link sent to ${auth.user!.email}',
                          ),
                        ),
                      );
                    },
                    child: const Text('Send Reset Link via Email'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;
    final wishlistCount = auth.wishlistProductIds.length;
    final isShopper = user?.role == 'shopper';
    final hasAvatar = user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Profile & Settings',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navy900,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await auth.refreshProfile();
          await _loadStats();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Header Card in Navy Gradient
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: KelalColors.navyGradient,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _isUploadingAvatar
                          ? null
                          : () => _pickAndUploadAvatar(auth),
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 34,
                            backgroundColor: AppColors.amber500,
                            backgroundImage: hasAvatar
                                ? CachedNetworkImageProvider(user.avatarUrl!)
                                : null,
                            child: _isUploadingAvatar
                                ? const CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppColors.navy950,
                                  )
                                : (!hasAvatar
                                    ? Text(
                                        (user?.fullName.isNotEmpty == true
                                                ? user!.fullName[0]
                                                : 'U')
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 26,
                                          color: AppColors.navy950,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      )
                                    : null),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 14,
                                color: AppColors.navy900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? 'KelalShop User',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.email ?? '',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.navy200,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.amber500,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isShopper
                                  ? 'IMPORTER / SHOPPER'
                                  : (user?.role == 'admin' ||
                                          user?.role == 'staff')
                                      ? user!.role.toUpperCase()
                                      : 'BUYER',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy950,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Marketplace Activity Section
              const Text(
                'Marketplace Activity',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy900,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      count: '$_ordersCount',
                      label: 'My Orders',
                      icon: Icons.receipt_long_outlined,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const OrderHistoryScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      count: '$wishlistCount',
                      label: 'Favorites',
                      icon: Icons.bookmark_border_rounded,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              wishlistCount == 0
                                  ? 'No favorites yet — tap the heart on products'
                                  : '$wishlistCount saved favorite items',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      count: '$_reviewsCount',
                      label: 'Reviews',
                      icon: Icons.star_border_rounded,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _reviewsCount == 0
                                  ? 'No reviews submitted yet'
                                  : 'You have submitted $_reviewsCount review(s)',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Settings Menu List
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.slate200),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Column(
                  children: [
                    _SettingsTile(
                      icon: Icons.settings_outlined,
                      title: 'Account Settings',
                      subtitle: user?.phone ?? 'Edit name, phone & city',
                      onTap: () => _openAccountSettings(auth),
                    ),
                    const Divider(height: 1, color: AppColors.slate100),
                    _SettingsTile(
                      icon: Icons.location_on_outlined,
                      title: 'Saved Delivery Addresses',
                      subtitle: user?.location ?? 'Manage delivery locations',
                      onTap: () => _openSavedAddresses(auth),
                    ),
                    const Divider(height: 1, color: AppColors.slate100),
                    _SettingsTile(
                      icon: Icons.storefront_outlined,
                      title: 'Seller Hub & Product Listings',
                      subtitle: isShopper
                          ? 'Manage listings & incoming orders'
                          : 'Post products & manage your store',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SellerHubScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, color: AppColors.slate100),
                    _SettingsTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'AI Support Chat & FAQ',
                      onTap: () => FloatingChatButton.openChatSheet(context),
                    ),
                    const Divider(height: 1, color: AppColors.slate100),
                    _SettingsTile(
                      icon: Icons.lock_outline_rounded,
                      title: 'Security & Password',
                      onTap: () => _openSecurityPassword(auth),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Log Out Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => auth.logout(),
                  icon: const Icon(
                    Icons.logout,
                    color: AppColors.errorRed,
                    size: 20,
                  ),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(
                      color: AppColors.errorRed,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: AppColors.errorRedBg,
                      width: 1.5,
                    ),
                    backgroundColor: AppColors.errorRedBg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String count;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _MetricCard({
    required this.count,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.slate200),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.amber600, size: 22),
            const SizedBox(height: 8),
            Text(
              count,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.navy900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.slate500,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(
          color: AppColors.slate50,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.navy900, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.navy900,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.amber700),
            )
          : null,
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.slate400,
        size: 22,
      ),
      onTap: onTap,
    );
  }
}
