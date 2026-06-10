import 'package:accounting_flutter/model/response_model/admin_online_order_detail_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/admin_online_orders_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminOrderDetailScreen extends StatefulWidget {
  final int orderId;
  final String orderNumber;
  
  const AdminOrderDetailScreen({
    super.key,
    required this.orderId,
    required this.orderNumber,
  });

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  static const List<Map<String, dynamic>> _statusOptions = [
    {'value': 0, 'name': 'Pending',         'color': Color(0xFFFFB547)},
    {'value': 1, 'name': 'Confirmed',       'color': Color(0xFF28C76F)},
    {'value': 2, 'name': 'Processing',      'color': Color(0xFF2563EB)},
    {'value': 3, 'name': 'OutForDelivery',  'color': Color(0xFF00BAD1)},
    {'value': 4, 'name': 'Delivered',       'color': Color(0xFF28C76F)},
    {'value': 5, 'name': 'Cancelled',       'color': Color(0xFFEA5455)},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminOnlineOrdersController>().fetchOrderDetail(widget.orderId);
    });
  }

  void _showConvertDialog(AdminOnlineOrderDetail detail) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text('Convert to POS Sale',
            style: appTextStyle(16, FontWeight.w700, AppColors.primaryTextColor)),
        content: Text(
          'This will create a POS bill for order ${detail.orderNumber}. Continue?',
          style: appTextStyle(13, FontWeight.w400, AppColors.primaryTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context
                  .read<AdminOnlineOrdersController>()
                  .convertToPos(detail.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF28C76F),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Convert',
                style: appTextStyle(13, FontWeight.w600, AppColors.whiteColor)),
          ),
        ],
      ),
    );
  }

  void _showStatusSheet(AdminOnlineOrderDetail detail) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final maxHeight = MediaQuery.of(ctx).size.height * 0.75;
        return Consumer<AdminOnlineOrdersController>(
          builder: (ctx, controller, _) {
            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Update Order Status',
                            style: appTextStyle(
                                15, FontWeight.w700, AppColors.primaryTextColor)),
                        const SizedBox(height: 4),
                        Text('Current: ${detail.status}',
                            style: appTextStyle(
                                12, FontWeight.w400, AppColors.mediumGrey)),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (controller.isStatusUpdating)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(ctx).padding.bottom + 16,
                        ),
                        child: Column(
                          children: _statusOptions.map((opt) {
                            final isCurrent = detail.status.toLowerCase() ==
                                (opt['name'] as String).toLowerCase();
                            return ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              leading: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: opt['color'] as Color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              title: Text(
                                opt['name'] as String,
                                style: appTextStyle(
                                  13,
                                  isCurrent ? FontWeight.w700 : FontWeight.w500,
                                  isCurrent
                                      ? AppColors.primaryBlueColor
                                      : AppColors.primaryTextColor,
                                ),
                              ),
                              trailing: isCurrent
                                  ? Icon(Icons.check_circle,
                                      size: 18, color: AppColors.primaryBlueColor)
                                  : null,
                              onTap: isCurrent
                                  ? null
                                  : () async {
                                      Navigator.pop(ctx);
                                      await controller.updateOrderStatus(
                                          widget.orderId, opt['value'] as int);
                                    },
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightGrey,
      appBar: CustomAppBar(
        title: widget.orderNumber,
        showBackButton: true,
        callback: () => Navigator.pop(context),
      ),
      body: Consumer<AdminOnlineOrdersController>(
        builder: (context, controller, _) {
          if (controller.isDetailLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (controller.detailErrorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: AppColors.lightRed),
                  const SizedBox(height: 12),
                  Text(
                    controller.detailErrorMessage!,
                    style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () =>
                        controller.fetchOrderDetail(widget.orderId),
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

          final detail = controller.orderDetail;
          if (detail == null) return const SizedBox.shrink();

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _OrderSummaryCard(detail: detail),
                      const SizedBox(height: 12),
                      _DeliveryCard(detail: detail),
                      const SizedBox(height: 12),
                      _ItemsCard(detail: detail),
                      const SizedBox(height: 12),
                      _PricingCard(detail: detail),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              // Bottom action buttons
              Container(
                color: AppColors.whiteColor,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (detail.status == 'Confirmed' && (detail.billNo == null || detail.billNo!.isEmpty))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: controller.isConverting
                                ? null
                                : () => _showConvertDialog(detail),
                            icon: const Icon(Icons.point_of_sale, size: 18),
                            label: Text(
                              'Convert to POS Sale',
                              style: appTextStyle(
                                  14, FontWeight.w600, AppColors.whiteColor),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF28C76F),
                              disabledBackgroundColor: const Color(0xFF28C76F).withValues(alpha: 0.5),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: controller.isStatusUpdating
                            ? null
                            : () => _showStatusSheet(detail),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(
                          'Update Status',
                          style: appTextStyle(
                              14, FontWeight.w600, AppColors.whiteColor),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          disabledBackgroundColor:
                              AppColors.primaryBlueColor.withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─── Order Summary ────────────────────────────────────────────────────────────

class _OrderSummaryCard extends StatelessWidget {
  final AdminOnlineOrderDetail detail;
  const _OrderSummaryCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        DateFormat('dd MMM yyyy, hh:mm a').format(detail.placedAt.toLocal());
    final statusColor = _statusColor(detail.status);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Order Info',
                  style: appTextStyle(
                      14, FontWeight.w700, AppColors.primaryTextColor)),
              _StatusBadge(status: detail.status, color: statusColor),
            ],
          ),
          const SizedBox(height: 12),
          _InfoRow(icon: Icons.tag, label: 'Order No', value: detail.orderNumber),
          _InfoRow(icon: Icons.payment_outlined, label: 'Payment', value: detail.paymentMethod),
          _InfoRow(icon: Icons.access_time, label: 'Placed At', value: formattedDate),
          if (detail.billNo != null && detail.billNo!.isNotEmpty)
            _InfoRow(icon: Icons.receipt_long_outlined, label: 'Bill No', value: detail.billNo!),
        ],
      ),
    );
  }
}

// ─── Delivery Card ────────────────────────────────────────────────────────────

class _DeliveryCard extends StatelessWidget {
  final AdminOnlineOrderDetail detail;
  const _DeliveryCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Delivery Details',
              style: appTextStyle(
                  14, FontWeight.w700, AppColors.primaryTextColor)),
          const SizedBox(height: 12),
          _InfoRow(
              icon: Icons.person_outline,
              label: 'Receiver',
              value: detail.receiverName),
          _InfoRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: detail.receiverPhone),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                final phone = detail.receiverPhone.replaceAll(RegExp(r'[^\d+]'), '');
                if (phone.isNotEmpty) {
                  launchUrl(Uri.parse('tel:$phone'));
                }
              },
              icon: const Icon(Icons.call, size: 18, color: Color(0xFF28C76F)),
              label: Text('Call Customer',
                  style: appTextStyle(
                      13, FontWeight.w600, const Color(0xFF28C76F))),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF28C76F),
                side: const BorderSide(color: Color(0xFF28C76F)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (detail.deliveryAddress != null &&
              detail.deliveryAddress!.isNotEmpty)
            _InfoRow(
                icon: Icons.location_on_outlined,
                label: 'Address',
                value: detail.deliveryAddress!,
                maxLines: 3),
          if (detail.deliveryInstructions != null &&
              detail.deliveryInstructions!.isNotEmpty)
            _InfoRow(
                icon: Icons.info_outline,
                label: 'Instructions',
                value: detail.deliveryInstructions!,
                maxLines: 2),
          if (detail.deliveryNote != null && detail.deliveryNote!.isNotEmpty)
            _InfoRow(
                icon: Icons.note_outlined,
                label: 'Note',
                value: detail.deliveryNote!,
                maxLines: 2),
          if (detail.deliveryLatitude != null &&
              detail.deliveryLongitude != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  final url =
                      'https://www.google.com/maps/dir/?api=1&destination=${detail.deliveryLatitude},${detail.deliveryLongitude}';
                  launchUrl(Uri.parse(url),
                      mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.directions, size: 18),
                label: Text('Navigate to Delivery',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryBlueColor)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlueColor,
                  side: BorderSide(color: AppColors.primaryBlueColor),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Items Card ───────────────────────────────────────────────────────────────

class _ItemsCard extends StatelessWidget {
  final AdminOnlineOrderDetail detail;
  const _ItemsCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    final currency =
        NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Items (${detail.items.length})',
              style: appTextStyle(
                  14, FontWeight.w700, AppColors.primaryTextColor)),
          const SizedBox(height: 12),
          ...detail.items.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;
            return Column(
              children: [
                if (i > 0) ...[
                  const SizedBox(height: 10),
                  const _DashedDivider(),
                  const SizedBox(height: 10),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Index badge
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: appTextStyle(
                            11, FontWeight.w700, AppColors.primaryBlueColor),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.variantLabel != null
                                ? '${item.itemName} — ${item.variantLabel}'
                                : item.itemName,
                            style: appTextStyle(
                                13, FontWeight.w600, AppColors.primaryTextColor),
                          ),
                          if (item.unitLabel != null)
                            Text(
                              item.unitLabel!,
                              style: appTextStyle(
                                  11, FontWeight.w400, AppColors.mediumGrey),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          currency.format(item.lineTotal),
                          style: appTextStyle(
                              13, FontWeight.w700, AppColors.primaryTextColor),
                        ),
                        Text(
                          '${currency.format(item.unitPrice)} × ${item.quantity}',
                          style: appTextStyle(
                              11, FontWeight.w400, AppColors.mediumGrey),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

// ─── Pricing Card ─────────────────────────────────────────────────────────────

class _PricingCard extends StatelessWidget {
  final AdminOnlineOrderDetail detail;
  const _PricingCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    final currency =
        NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

    return _Card(
      child: Column(
        children: [
          _PriceRow(label: 'Sub Total', value: currency.format(detail.subTotal)),
          const SizedBox(height: 6),
          _PriceRow(
              label: 'Delivery Fee', value: currency.format(detail.deliveryFee)),
          const SizedBox(height: 6),
          _PriceRow(
              label: 'Handling Fee', value: currency.format(detail.handlingFee)),
          const SizedBox(height: 10),
          const _DashedDivider(),
          const SizedBox(height: 10),
          _PriceRow(
            label: 'Total',
            value: currency.format(detail.totalAmount),
            isTotal: true,
          ),
        ],
      ),
    );
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final int maxLines;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.mediumGrey),
          const SizedBox(width: 8),
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: appTextStyle(
                  12, FontWeight.w500, AppColors.primaryTextColor,
                  null, null, maxLines > 1 ? TextOverflow.visible : null),
              maxLines: maxLines,
              overflow:
                  maxLines > 1 ? TextOverflow.visible : TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isTotal;

  const _PriceRow({
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: appTextStyle(
            isTotal ? 14 : 13,
            isTotal ? FontWeight.w700 : FontWeight.w400,
            isTotal ? AppColors.primaryTextColor : AppColors.mediumGrey,
          ),
        ),
        Text(
          value,
          style: appTextStyle(
            isTotal ? 15 : 13,
            isTotal ? FontWeight.w700 : FontWeight.w500,
            isTotal ? AppColors.primaryTextColor : AppColors.primaryTextColor,
          ),
        ),
      ],
    );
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

Color _statusColor(String status) {
  switch (status.toLowerCase()) {
    case 'pending':
      return const Color(0xFFFFB547);
    case 'confirmed':
      return const Color(0xFF28C76F);
    case 'processing':
      return const Color(0xFF2563EB);
    case 'shipped':
      return const Color(0xFF00BAD1);
    case 'delivered':
      return const Color(0xFF28C76F);
    case 'cancelled':
      return const Color(0xFFEA5455);
    default:
      return const Color(0xFF7B7B7B);
  }
}
