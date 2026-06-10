import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_adjustment_history_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/inventory_screens/stock_adjustment_history_screen/controller/stock_adjustment_history_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/stock_adjustment_history_screen/widgets/stock_adjustment_history_filter_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class StockAdjustmentHistoryScreen extends StatefulWidget {
  const StockAdjustmentHistoryScreen({super.key});

  @override
  State<StockAdjustmentHistoryScreen> createState() =>
      _StockAdjustmentHistoryScreenState();
}

class _StockAdjustmentHistoryScreenState
    extends State<StockAdjustmentHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StockAdjustmentHistoryController>().resetData();
      _showFilterDialog(isInitial: true);
    });
  }

  Future<void> _showFilterDialog({bool isInitial = false}) async {
    final controller = context.read<StockAdjustmentHistoryController>();
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      isDismissible: !isInitial,
      enableDrag: !isInitial,
      backgroundColor: Colors.transparent,
      builder: (context) => StockAdjustmentHistoryFilterDialog(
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
      await controller.fetchStockAdjustmentHistory(context: context);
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
        title: 'Stock Adjustment History',
        showBackButton: true,
        actions: [
          Consumer<StockAdjustmentHistoryController>(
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
                        ? Border.all(color: AppColors.primaryBlueColor, width: 1)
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
      body: Consumer<StockAdjustmentHistoryController>(
        builder: (context, controller, child) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = controller.items;
          if (items.isEmpty) {
            return Center(
              child: AppText(
                text: 'No stock adjustment history found',
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) =>
                _buildCard(items[index], width),
          );
        },
      ),
    );
  }

  Widget _buildCard(StockAdjustmentHistoryItem item, double width) {
    final isIncrement = item.operation == 'Increment';
    final operationColor = isIncrement ? Colors.green : Colors.redAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
          // Top row: item name + operation badge + code
          Row(
            children: [
              Expanded(
                child: AppText(
                  text: item.itemName ?? '-',
                  style: appTextStyle(13, FontWeight.w700, AppColors.primaryTextColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: operationColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isIncrement
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      size: 12,
                      color: operationColor,
                    ),
                    const SizedBox(width: 3),
                    AppText(
                      text: item.operation ?? '-',
                      style: appTextStyle(10, FontWeight.w600, operationColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Second row: item code + adjustment code + date
          Row(
            children: [
              AppText(
                text: 'Code: ${item.itemCode ?? '-'}',
                style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
              ),
              if (item.stockAdjustmentCode != null &&
                  item.stockAdjustmentCode!.isNotEmpty) ...[
                const SizedBox(width: 10),
                AppText(
                  text: item.stockAdjustmentCode!,
                  style: appTextStyle(11, FontWeight.w600, AppColors.primaryBlueColor),
                ),
              ],
              const Spacer(),
              Icon(Icons.calendar_month, size: 12, color: AppColors.mediumGrey),
              const SizedBox(width: 3),
              AppText(
                text: _formatDate(item.adjustmentDate),
                style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Stock info row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildStockInfo('Current', item.currentStock, AppColors.primaryTextColor),
                ),
                Container(width: 1, height: 24, color: Colors.grey.shade300),
                Expanded(
                  child: _buildStockInfo('Adjusted', item.adjustmentStock, AppColors.primaryBlueColor),
                ),
                Container(width: 1, height: 24, color: Colors.grey.shade300),
                Expanded(
                  child: _buildStockInfo('Change', item.changeStock, operationColor, showSign: true),
                ),
              ],
            ),
          ),
          // Reason row (only if present)
          if (item.reason != null && item.reason!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.info_outline, size: 12, color: AppColors.mediumGrey),
                const SizedBox(width: 4),
                AppText(
                  text: item.reason!,
                  style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStockInfo(String label, num? value, Color color,
      {bool showSign = false}) {
    String displayValue = '-';
    if (value != null) {
      if (showSign && value > 0) {
        displayValue = '+${_formatNumber(value)}';
      } else {
        displayValue = _formatNumber(value);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AppText(
          text: label,
          style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
        ),
        const SizedBox(height: 2),
        AppText(
          text: displayValue,
          style: appTextStyle(13, FontWeight.w700, color),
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

  String _formatNumber(num value) {
    if (value == value.toInt()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }
}
