import 'package:flutter/material.dart';
import '../constants/theme.dart';
import '../models/order_model.dart';
import '../services/supabase_service.dart';
import '../widgets/state_views.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  late Future<List<OrderModel>> _ordersFuture;
  String _selectedFilter = 'All Orders';

  final List<String> _filters = [
    'All Orders',
    'Processing',
    'Shipped',
    'Delivered',
  ];

  @override
  void initState() {
    super.initState();
    _ordersFuture = _supabaseService.getMyOrders();
  }

  void _refresh() {
    setState(() {
      _ordersFuture = _supabaseService.getMyOrders();
    });
  }

  Color _getStatusBg(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return AppColors.infoBlueBg;
      case 'shipped':
        return AppColors.indigoShippedBg;
      case 'delivered':
        return AppColors.successGreenBg;
      case 'cancelled':
        return AppColors.errorRedBg;
      default:
        return AppColors.amber100;
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return AppColors.infoBlue;
      case 'shipped':
        return AppColors.indigoShipped;
      case 'delivered':
        return AppColors.successGreen;
      case 'cancelled':
        return AppColors.errorRed;
      default:
        return AppColors.amber800;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'My Orders',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.navy900,
          ),
        ),
      ),
      body: Column(
        children: [
          // Status Filter Tabs
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final isSelected = _selectedFilter == filter;

                  return GestureDetector(
                    onTap: () => setState(() => _selectedFilter = filter),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.navy900 : AppColors.slate100,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          filter,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : AppColors.slate600,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Orders List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _refresh(),
              color: AppColors.amber500,
              child: FutureBuilder<List<OrderModel>>(
                future: _ordersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const InlineLoading(label: 'Loading orders…');
                  }

                  if (snapshot.hasError) {
                    return AppErrorState(
                      message: snapshot.error.toString(),
                      onRetry: _refresh,
                    );
                  }

                  var orders = snapshot.data ?? [];

                  if (_selectedFilter != 'All Orders') {
                    orders = orders.where((o) {
                      if (_selectedFilter == 'Processing') {
                        return o.status == 'pending' || o.status == 'accepted';
                      } else if (_selectedFilter == 'Shipped') {
                        return o.status == 'shipped';
                      } else if (_selectedFilter == 'Delivered') {
                        return o.status == 'delivered';
                      }
                      return true;
                    }).toList();
                  }

                  if (orders.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: const BoxDecoration(
                                color: AppColors.amber100,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.receipt_long_outlined,
                                size: 40,
                                color: AppColors.amber700,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No ${_selectedFilter == "All Orders" ? "" : _selectedFilter} Orders',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Your placed orders with verified shoppers will appear here for tracking.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.slate500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      final bg = _getStatusBg(order.status);
                      final textColor = _getStatusTextColor(order.status);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.slate200),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Order #${order.id.length > 8 ? order.id.substring(0, 8).toUpperCase() : order.id}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: AppColors.navy900,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    order.status.toUpperCase(),
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Placed on ${order.formattedDate}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.slate400,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Divider(height: 1, color: AppColors.slate100),
                            const SizedBox(height: 12),
                            Text(
                              order.productName ?? 'Imported Product',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Total: ${order.formattedTotal}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: AppColors.amber600,
                                  ),
                                ),
                                Text(
                                  'Importer: ${order.shopperName ?? "Verified Shopper"}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.slate500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
