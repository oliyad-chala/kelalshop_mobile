import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../models/category_model.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';
import 'auth/login_screen.dart';
import 'seller_hub_screen.dart';

class PostProductScreen extends StatefulWidget {
  final bool embeddedInTab;

  const PostProductScreen({super.key, this.embeddedInTab = false});

  @override
  State<PostProductScreen> createState() => _PostProductScreenState();
}

class _PostProductScreenState extends State<PostProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supabaseService = SupabaseService();
  final _picker = ImagePicker();

  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController(text: '1');
  final _locationController = TextEditingController(text: 'Addis Ababa');
  final _brandController = TextEditingController();
  final _phoneController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageUrlController = TextEditingController();

  late Future<List<CategoryModel>> _categoriesFuture;
  String? _selectedCategoryId;
  String _selectedCondition = 'New';
  bool _isPriceOnCall = false;
  bool _isSubmitting = false;

  final List<({Uint8List bytes, String ext, String name})> _pickedImages = [];

  static const List<String> _conditions = ['New', 'Like New', 'Used'];

  @override
  void initState() {
    super.initState();
    _categoriesFuture = _supabaseService.getCategories();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user?.phone != null && user!.phone!.isNotEmpty) {
      _phoneController.text = user.phone!;
    }
    if (user?.location != null && user!.location!.isNotEmpty) {
      _locationController.text = user.location!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _locationController.dispose();
    _brandController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    try {
      final files = await _picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (files.isEmpty) return;
      for (final file in files) {
        if (_pickedImages.length >= 5) break;
        final bytes = await file.readAsBytes();
        final ext = file.name.contains('.')
            ? file.name.split('.').last.toLowerCase()
            : 'jpg';
        _pickedImages.add((bytes: bytes, ext: ext, name: file.name));
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
  }

  Future<void> _pickFromCamera() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;
      if (_pickedImages.length >= 5) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Maximum 5 images per product.')),
          );
        }
        return;
      }
      final bytes = await file.readAsBytes();
      final ext = file.name.contains('.')
          ? file.name.split('.').last.toLowerCase()
          : 'jpg';
      setState(() {
        _pickedImages.add((bytes: bytes, ext: ext, name: file.name));
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera unavailable: $e')),
        );
      }
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _priceController.clear();
    _stockController.text = '1';
    _brandController.clear();
    _descriptionController.clear();
    _imageUrlController.clear();
    setState(() {
      _pickedImages.clear();
      _isPriceOnCall = false;
      _selectedCondition = 'New';
    });
  }

  Future<void> _submitProduct() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null || _selectedCategoryId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a product category.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final parsedPrice = _isPriceOnCall
        ? 0.0
        : (double.tryParse(_priceController.text.replaceAll(',', '').trim()) ??
            0.0);
    final parsedStock = int.tryParse(_stockController.text.trim()) ?? 1;
    final urlText = _imageUrlController.text.trim();

    final res = await _supabaseService.createProductListing(
      name: _nameController.text,
      categoryId: _selectedCategoryId!,
      price: parsedPrice,
      isPriceOnCall: _isPriceOnCall,
      stock: parsedStock > 0 ? parsedStock : 1,
      location: _locationController.text.trim().isEmpty
          ? 'Addis Ababa'
          : _locationController.text.trim(),
      description: _descriptionController.text,
      condition: _selectedCondition,
      brandOrMaterial: _brandController.text,
      contactPhone: _phoneController.text,
      images: _pickedImages
          .map((e) => (bytes: e.bytes, ext: e.ext))
          .toList(),
      imageUrls: urlText.isNotEmpty ? [urlText] : const [],
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.error!),
          backgroundColor: AppColors.errorRed,
        ),
      );
      return;
    }

    if (!widget.embeddedInTab) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product posted! Sent for admin review.'),
          backgroundColor: AppColors.verifiedEmerald,
        ),
      );
      Navigator.pop(context, true);
      return;
    }

    _resetForm();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.verifiedEmerald),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Product Submitted',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
            ),
          ],
        ),
        content: const Text(
          'Your product has been posted and is pending review. You can manage it anytime in Seller Hub.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Post Another'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SellerHubScreen()),
              );
            },
            child: const Text('Open Seller Hub'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.screenCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: !widget.embeddedInTab,
        title: const Text(
          'Post a Product',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.navy950,
          ),
        ),
        actions: [
          if (auth.isAuthenticated)
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SellerHubScreen()),
                );
              },
              icon: const Icon(Icons.storefront_outlined, size: 18),
              label: const Text(
                'Seller Hub',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
      body: !auth.isAuthenticated
          ? _buildSignInPrompt(context)
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionCard(
                      title: 'Product Photos',
                      subtitle: 'Add up to 5 clear photos (first image is main)',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (var i = 0; i < _pickedImages.length; i++)
                                Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Image.memory(
                                        _pickedImages[i].bytes,
                                        width: 84,
                                        height: 84,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    if (i == 0)
                                      Positioned(
                                        left: 4,
                                        bottom: 4,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary500,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'Main',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.navy950,
                                            ),
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      right: 4,
                                      top: 4,
                                      child: GestureDetector(
                                        onTap: () => setState(
                                          () => _pickedImages.removeAt(i),
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              if (_pickedImages.length < 5)
                                InkWell(
                                  onTap: _pickFromGallery,
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    width: 84,
                                    height: 84,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary50,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.primary500,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: const Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.add_photo_alternate_outlined,
                                          color: AppColors.primary600,
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Gallery',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (_pickedImages.length < 5)
                                InkWell(
                                  onTap: _pickFromCamera,
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    width: 84,
                                    height: 84,
                                    decoration: BoxDecoration(
                                      color: AppColors.screenCanvas,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.slate200,
                                      ),
                                    ),
                                    child: const Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.camera_alt_outlined,
                                          color: AppColors.navy900,
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Camera',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.navy900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _imageUrlController,
                            decoration: _inputDecoration(
                              'Or paste image URL (optional)',
                              Icons.link_rounded,
                            ),
                            keyboardType: TextInputType.url,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildSectionCard(
                      title: 'Product Details',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: _nameController,
                            decoration: _inputDecoration(
                              'Product Name *',
                              Icons.inventory_2_outlined,
                            ),
                            validator: (v) => (v == null || v.trim().length < 2)
                                ? 'Enter a product name'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          FutureBuilder<List<CategoryModel>>(
                            future: _categoriesFuture,
                            builder: (context, snapshot) {
                              final categories = snapshot.data ?? [];
                              if (categories.isEmpty &&
                                  snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                return const LinearProgressIndicator(
                                  color: AppColors.primary500,
                                );
                              }
                              return DropdownButtonFormField<String>(
                                initialValue: _selectedCategoryId,
                                decoration: _inputDecoration(
                                  'Category *',
                                  Icons.category_outlined,
                                ),
                                items: categories
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c.id,
                                        child: Text(c.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _selectedCategoryId = val),
                                validator: (v) => (v == null || v.isEmpty)
                                    ? 'Select a category'
                                    : null,
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            activeTrackColor: AppColors.primary500,
                            title: const Text(
                              'Price on Call (Negotiable)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy950,
                              ),
                            ),
                            value: _isPriceOnCall,
                            onChanged: (v) => setState(() => _isPriceOnCall = v),
                          ),
                          if (!_isPriceOnCall) ...[
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _priceController,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration(
                                'Price in ETB *',
                                Icons.payments_outlined,
                              ),
                              validator: (v) {
                                if (_isPriceOnCall) return null;
                                final numVal = double.tryParse(
                                  (v ?? '').replaceAll(',', '').trim(),
                                );
                                if (numVal == null || numVal <= 0) {
                                  return 'Enter a valid price';
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _stockController,
                                  keyboardType: TextInputType.number,
                                  decoration: _inputDecoration(
                                    'Stock *',
                                    Icons.numbers_rounded,
                                  ),
                                  validator: (v) {
                                    final n = int.tryParse((v ?? '').trim());
                                    if (n == null || n < 1) {
                                      return 'Min 1';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedCondition,
                                  decoration: _inputDecoration(
                                    'Condition',
                                    Icons.verified_outlined,
                                  ),
                                  items: _conditions
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(c),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _selectedCondition = v);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _locationController,
                            decoration: _inputDecoration(
                              'Origin / Location (e.g. Dubai, UAE or Addis Ababa)',
                              Icons.location_on_outlined,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _brandController,
                            decoration: _inputDecoration(
                              'Brand / Material (optional)',
                              Icons.sell_outlined,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: _inputDecoration(
                              'Contact Phone (optional)',
                              Icons.phone_outlined,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _descriptionController,
                            maxLines: 4,
                            decoration: _inputDecoration(
                              'Description *',
                              Icons.description_outlined,
                            ),
                            validator: (v) =>
                                (v == null || v.trim().length < 5)
                                    ? 'Add a brief product description'
                                    : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submitProduct,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.navy950,
                                ),
                              )
                            : const Icon(Icons.publish_rounded),
                        label: Text(
                          _isSubmitting ? 'Publishing...' : 'Publish Product',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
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

  Widget _buildSignInPrompt(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: AppColors.primary50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_business_rounded,
                size: 40,
                color: AppColors.primary600,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Sign In to Sell on KelalShop',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.navy950,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Post your imported or local products and manage customer orders from your Seller Hub.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppColors.navy500,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: const Text(
                  'Sign In to Continue',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.navy950,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppColors.navy500),
            ),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20, color: AppColors.navy500),
      filled: true,
      fillColor: AppColors.screenCanvas,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.slate200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.slate200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary500, width: 1.5),
      ),
    );
  }
}
