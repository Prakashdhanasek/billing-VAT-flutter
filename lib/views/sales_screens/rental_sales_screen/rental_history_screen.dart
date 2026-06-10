import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/controller/rental_history_controller.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/model/rental_history_model.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/widgets/rental_history_filter_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class RentalHistoryScreen extends StatefulWidget {
  const RentalHistoryScreen({super.key});

  @override
  State<RentalHistoryScreen> createState() => _RentalHistoryScreenState();
}

class _RentalHistoryScreenState extends State<RentalHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RentalHistoryController>().resetData();
      _showFilterDialog(isInitial: true);
    });
  }

  Future<void> _showFilterDialog({bool isInitial = false}) async {
    final controller = context.read<RentalHistoryController>();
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
      await controller.fetchRentalHistory(context: context);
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
        title: 'Rental History',
        showBackButton: true,
        actions: [
          Consumer<RentalHistoryController>(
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
      body: Consumer<RentalHistoryController>(
        builder: (context, controller, child) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = controller.items;
          if (items.isEmpty) {
            return Center(
              child: AppText(
                text: 'No rental history found',
                style:
                    appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            );
          }

          return ListView.separated(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) =>
                _buildCard(items[index], width),
          );
        },
      ),
    );
  }

  Widget _buildCard(RentalHistoryItem item, double width) {
    final statusColor = _getStatusColor(item.status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Row 1: Customer Name + Status Badge ──
          Row(
            children: [
              Icon(Icons.person_outline_rounded,
                  size: 16, color: AppColors.mediumGrey),
              const SizedBox(width: 6),
              Expanded(
                child: AppText(
                  text: item.customerName ?? '-',
                  style: appTextStyle(
                      14, FontWeight.w700, AppColors.primaryTextColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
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
          const SizedBox(height: 8),

          // ── Row 2: Reference No + Bill Date ──
          Row(
            children: [
              Icon(Icons.receipt_long_outlined,
                  size: 13, color: AppColors.mediumGrey),
              const SizedBox(width: 4),
              AppText(
                text: item.referenceNo ?? 'No Reference',
                style: appTextStyle(
                    12,
                    FontWeight.w600,
                    item.referenceNo != null
                        ? AppColors.primaryBlueColor
                        : AppColors.mediumGrey),
              ),
              const Spacer(),
              Icon(Icons.calendar_month,
                  size: 13, color: AppColors.mediumGrey),
              const SizedBox(width: 4),
              AppText(
                text: _formatDate(item.billDate),
                style:
                    appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ── Row 3: Summary Info Bar ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildInfoColumn(
                      'Total', '₹${_formatAmount(item.total)}',
                      AppColors.primaryTextColor),
                ),
                Container(
                    width: 1, height: 28, color: Colors.grey.shade300),
                Expanded(
                  child: _buildInfoColumn(
                      'Advance', '₹${_formatAmount(item.advancePaymentAmount)}',
                      AppColors.primaryBlueColor),
                ),
                Container(
                    width: 1, height: 28, color: Colors.grey.shade300),
                Expanded(
                  child: _buildInfoColumn(
                      'Invoice',
                      (item.invoice ?? 'Not Generated').toUpperCase(),
                      item.invoice?.toLowerCase() == 'generated'
                          ? Colors.green
                          : Colors.orange),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value, Color valueColor) {
    return Column(
      children: [
        AppText(
          text: label,
          style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
        ),
        const SizedBox(height: 3),
        AppText(
          text: value,
          style: appTextStyle(12, FontWeight.w700, valueColor),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) return '-';
    try {
      return DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.parse(value));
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
