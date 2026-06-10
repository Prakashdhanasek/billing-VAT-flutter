import 'dart:async';

import 'package:accounting_flutter/model/response_model/admin_online_order_model.dart';
import 'package:accounting_flutter/services/order_hub_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/admin_online_orders_controller.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/ui/admin_order_detail_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminOnlineOrdersScreen extends StatefulWidget {
  const AdminOnlineOrdersScreen({super.key});

  @override
  State<AdminOnlineOrdersScreen> createState() =>
      _AdminOnlineOrdersScreenState();
}

class _AdminOnlineOrdersScreenState extends State<AdminOnlineOrdersScreen> {
  static const List<String> _statusFilters = [
    'All',
    'Pending',
    'Confirmed',
    'Processing',
    'Shipped',
    'Delivered',
    'Cancelled',
  ];

  StreamSubscription<AdminOnlineOrder>? _hubSubscription;
  bool _hasNewOrders = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminOnlineOrdersController>().fetchOrders();
      _subscribeToHub();
    });
  }

  void _subscribeToHub() {
    final hub = context.read<OrderHubService>();
    _hubSubscription = hub.onNewOrder.listen((order) {
      if (!mounted) return;
      setState(() => _hasNewOrders = true);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _hubSubscription?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<AdminOnlineOrdersController>().loadMoreOrders();
    }
  }

  Future<void> _onRefresh() async {
    final controller = context.read<AdminOnlineOrdersController>();
    await controller.fetchOrders(status: controller.selectedStatus);
    if (mounted) setState(() => _hasNewOrders = false);
  }

  void _onFilterTap(String filter) {
    final status = filter == 'All' ? null : filter;
    context.read<AdminOnlineOrdersController>().fetchOrders(status: status);
    setState(() => _hasNewOrders = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrey,
      appBar: CustomAppBar(
        title: 'Online Orders',
        showBackButton: true,
        callback: () => Navigator.pop(context),
      ),
      body: Column(
        children: [
          // Filter chips row
          Container(
            color: AppColors.whiteColor,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Consumer<AdminOnlineOrdersController>(
              builder: (context, controller, _) {
                final selected = controller.selectedStatus ?? 'All';
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _statusFilters.map((filter) {
                      final isActive = filter == selected ||
                          (filter == 'All' && controller.selectedStatus == null);
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => _onFilterTap(filter),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primaryBlueColor
                                  : AppColors.lightGrey,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isActive
                                    ? AppColors.primaryBlueColor
                                    : AppColors.borderColor,
                              ),
                            ),
                            child: Text(
                              filter,
                              style: appTextStyle(
                                12,
                                FontWeight.w600,
                                isActive
                                    ? AppColors.whiteColor
                                    : AppColors.mediumGrey,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
          // New-order notification banner
          if (_hasNewOrders)
            GestureDetector(
              onTap: _onRefresh,
              child: Container(
                width: double.infinity,
                color: AppColors.primaryBlueColor,
                padding:
                    const EdgeInsets.symmetric(vertical: 9, horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.arrow_upward,
                        size: 14, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      'New orders received — tap to refresh',
                      style:
                          appTextStyle(12, FontWeight.w600, Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          // Body
          Expanded(
            child: Consumer<AdminOnlineOrdersController>(
        builder: (context, controller, _) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (controller.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline,
                      size: 48, color: AppColors.lightRed),
                  const SizedBox(height: 12),
                  Text(
                    controller.errorMessage!,
                    style: appTextStyle(
                        14, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: controller.fetchOrders,
                    child: Text(
                      'Retry',
                      style: appTextStyle(
                          14, FontWeight.w600, AppColors.primaryBlueColor),
                    ),
                  ),
                ],
              ),
            );
          }

          if (controller.orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_bag_outlined,
                      size: 56, color: AppColors.hintTextColor),
                  const SizedBox(height: 12),
                  Text(
                    'No orders yet',
                    style: appTextStyle(
                        16, FontWeight.w500, AppColors.mediumGrey),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            color: AppColors.primaryBlueColor,
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: controller.orders.length + (controller.hasMorePages ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= controller.orders.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                final order = controller.orders[index];
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminOrderDetailScreen(
                        orderId: order.id,
                        orderNumber: order.orderNumber,
                      ),
                    ),
                  ),
                  child: _OrderCard(order: order),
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
  }
}

class _OrderCard extends StatelessWidget {
  final AdminOnlineOrder order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(order.status);
    final formattedDate =
        DateFormat('dd MMM yyyy, hh:mm a').format(order.placedAt.toLocal());
    final currencyFormat =
        NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowColor.withOpacity(0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: order number + status badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    order.orderNumber,
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryBlueColor),
                  ),
                ),
                const SizedBox(width: 8),
                _StatusBadge(status: order.status, color: statusColor),
              ],
            ),
            const SizedBox(height: 10),
            const _DashedDivider(),
            const SizedBox(height: 10),
            // Buyer name + phone
            Row(
              children: [
                Icon(Icons.person_outline,
                    size: 16, color: AppColors.mediumGrey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.buyerName,
                    style: appTextStyle(
                        13, FontWeight.w500, AppColors.primaryTextColor),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    final phone = order.buyerPhone.replaceAll(RegExp(r'[^\d+]'), '');
                    if (phone.isNotEmpty) {
                      launchUrl(Uri.parse('tel:$phone'));
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF28C76F).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.call,
                            size: 14, color: const Color(0xFF28C76F)),
                        const SizedBox(width: 4),
                        Text(
                          order.buyerPhone,
                          style: appTextStyle(
                              12, FontWeight.w500, const Color(0xFF28C76F)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Payment method + item count
            Row(
              children: [
                Icon(Icons.payment_outlined,
                    size: 16, color: AppColors.mediumGrey),
                const SizedBox(width: 6),
                Text(
                  order.paymentMethod,
                  style: appTextStyle(
                      13, FontWeight.w400, AppColors.primaryTextColor),
                ),
                const SizedBox(width: 16),
                Icon(Icons.shopping_cart_outlined,
                    size: 16, color: AppColors.mediumGrey),
                const SizedBox(width: 4),
                Text(
                  '${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'}',
                  style: appTextStyle(
                      13, FontWeight.w400, AppColors.primaryTextColor),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const _DashedDivider(),
            const SizedBox(height: 10),
            // Bottom row: date + total amount
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.access_time,
                        size: 14, color: AppColors.mediumGrey),
                    const SizedBox(width: 4),
                    Text(
                      formattedDate,
                      style: appTextStyle(
                          12, FontWeight.w400, AppColors.mediumGrey),
                    ),
                  ],
                ),
                Text(
                  currencyFormat.format(order.totalAmount),
                  style: appTextStyle(
                      15, FontWeight.w700, AppColors.primaryTextColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFFFFB547); // orange/yellow
      case 'confirmed':
        return const Color(0xFF28C76F); // green
      case 'processing':
        return const Color(0xFF2563EB); // blue
      case 'shipped':
        return const Color(0xFF00BAD1); // teal
      case 'delivered':
        return const Color(0xFF28C76F); // green
      case 'cancelled':
        return const Color(0xFFEA5455); // red
      default:
        return const Color(0xFF7B7B7B); // grey
    }
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter()),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    final paint = Paint()
      ..color = Colors.grey[400]!
      ..strokeWidth = 1;
    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(Offset(startX, 0), Offset(startX + dashWidth, 0), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) => false;
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final Color color;

  const _StatusBadge({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
      ),
      child: Text(
        status,
        style: appTextStyle(11, FontWeight.w600, color),
      ),
    );
  }
}
