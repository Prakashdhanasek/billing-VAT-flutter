import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/controller/rental_invoice_controller.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/model/rental_invoice_model.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/rental_return_screen.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/widgets/rental_history_filter_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class RentalInvoiceListScreen extends StatefulWidget {
  const RentalInvoiceListScreen({super.key});

  @override
  State<RentalInvoiceListScreen> createState() =>
      _RentalInvoiceListScreenState();
}

class _RentalInvoiceListScreenState extends State<RentalInvoiceListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RentalInvoiceController>().resetData();
      _showFilterDialog(isInitial: true);
    });
  }

  Future<void> _showFilterDialog({bool isInitial = false}) async {
    final controller = context.read<RentalInvoiceController>();
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      isDismissible: !isInitial,
      enableDrag: !isInitial,
      backgroundColor: Colors.transparent,
      builder: (context) => RentalHistoryFilterDialog(
        isInitial: isInitial,
        initialFromDate: controller.fromDate,
        initialToDate: controller.toDate,
        initialBranchId: controller.branchId,
      ),
    );

    if (result != null) {
      if (result['reset'] == true) {
        controller.resetData();
        return;
      }

      controller.setFilters(
        fromDate: result['fromDate'] as DateTime?,
        toDate: result['toDate'] as DateTime?,
        branchId: result['branchId'] as int?,
      );
      await controller.fetchRentalInvoices(context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Rental Invoices',
        showBackButton: true,
        actions: [
          Consumer<RentalInvoiceController>(
            builder: (context, controller, child) {
              return GestureDetector(
                onTap: () => _showFilterDialog(),
                child: Container(
                  padding: EdgeInsets.all(width * 0.02),
                  decoration: BoxDecoration(
                    color: controller.hasActiveFilters
                        ? AppColors.primaryBlueColor.withOpacity(0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: controller.hasActiveFilters
                        ? Border.all(
                            color: AppColors.primaryBlueColor, width: 1)
                        : null,
                  ),
                  child: Image.asset(
                    AppAssets.filter,
                    height: height * 0.023,
                    color: controller.hasActiveFilters
                        ? AppColors.primaryBlueColor
                        : null,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<RentalInvoiceController>(
        builder: (context, controller, child) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = controller.items;
          if (items.isEmpty) {
            return Center(
              child: AppText(
                text: 'No rental invoices found',
                style:
                    appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            );
          }

          return ListView.separated(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) => GestureDetector(
                onTap: () => _onInvoiceTap(items[index]),
                child: _buildInvoiceCard(items[index]),
            ),
          );
        },
      ),
    );
  }

  void _onInvoiceTap(RentalInvoiceItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RentalReturnScreen(
          referenceNo: item.referenceNo,
          branchId: item.branchId,
        ),
      ),
    );
  }

  Widget _buildInvoiceCard(RentalInvoiceItem item) {
    final statusColor = _getStatusColor(item.status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Row 1: Invoice Number + Status ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: item.invoice ?? '-',
                style: appTextStyle(
                    14, FontWeight.w700, AppColors.primaryTextColor),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AppText(
                  text: (item.status ?? '-').toUpperCase(),
                  style: appTextStyle(10, FontWeight.w700, statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // ── Row 2: Date & Time + Customer Name ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: _formatDate(item.billDate),
                style: appTextStyle(
                    11, FontWeight.w500, AppColors.mediumGrey),
              ),
              Flexible(
                child: AppText(
                  text: item.customerName ?? '-',
                  style: appTextStyle(
                      12, FontWeight.w600, AppColors.primaryTextColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: Colors.grey.shade200),
          const SizedBox(height: 10),

          // ── Row 3: Bill Date | Return Date | Total ──
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: 'Bill Date',
                      style: appTextStyle(
                          10, FontWeight.w500, AppColors.mediumGrey),
                    ),
                    const SizedBox(height: 2),
                    AppText(
                      text: _formatDateShort(item.billDate),
                      style: appTextStyle(
                          12, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: 'Return Date',
                      style: appTextStyle(
                          10, FontWeight.w500, AppColors.mediumGrey),
                    ),
                    const SizedBox(height: 2),
                    AppText(
                      text: _formatDateShort(item.returnDate),
                      style: appTextStyle(
                          12, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppText(
                    text: 'Total',
                    style: appTextStyle(
                        10, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  const SizedBox(height: 2),
                  AppText(
                    text: '₹${_formatAmount(item.total)}',
                    style: appTextStyle(
                        13, FontWeight.w700, AppColors.primaryBlueColor),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) return '-';
    try {
      return DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(value));
    } catch (_) {
      return value;
    }
  }

  String _formatDateShort(String? value) {
    if (value == null || value.isEmpty) return '-';
    try {
      return DateFormat('dd MMM yyyy').format(DateTime.parse(value));
    } catch (_) {
      return value;
    }
  }

  String _formatAmount(double? value) {
    if (value == null) return '0';
    if (value == value.toInt()) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      case 'returned':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return AppColors.mediumGrey;
    }
  }
}
