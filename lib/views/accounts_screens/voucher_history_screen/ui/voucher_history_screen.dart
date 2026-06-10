import 'package:accounting_flutter/model/response_model/master_reponse_model/voucher_history_report_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/accounts_screens/voucher_history_screen/controller/voucher_history_controller.dart';
import 'package:accounting_flutter/views/accounts_screens/voucher_history_screen/widgets/voucher_history_filter_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class VoucherHistoryScreen extends StatefulWidget {
  const VoucherHistoryScreen({super.key});

  @override
  State<VoucherHistoryScreen> createState() => _VoucherHistoryScreenState();
}

class _VoucherHistoryScreenState extends State<VoucherHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<VoucherHistoryController>().resetData();
      _showFilterDialog(isInitial: true);
    });
  }

  Future<void> _showFilterDialog({bool isInitial = false}) async {
    final controller = context.read<VoucherHistoryController>();
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      isDismissible: !isInitial,
      enableDrag: !isInitial,
      backgroundColor: Colors.transparent,
      builder: (context) => VoucherHistoryFilterDialog(
        isInitial: isInitial,
        initialFromDate: controller.fromDate,
        initialToDate: controller.toDate,
        initialBranchId: controller.branchId,
        initialVoucherType: controller.voucherType,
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
        voucherType: result['voucherType'] as String?,
      );
      await controller.fetchVoucherHistory(context: context);
    }
  }

  Future<void> _confirmDeleteVoucher(VoucherHistoryRow row) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.whiteColor,
          title: const Text('Delete Voucher'),
          content: const Text('Do you want to delete this voucher?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true && mounted) {
      await context.read<VoucherHistoryController>().deleteVoucher(
        context: context,
        row: row,
      );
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
        title: 'Voucher History',
        showBackButton: true,
        actions: [
          Consumer<VoucherHistoryController>(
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
                    color: controller.hasActiveFilters ? AppColors.primaryBlueColor : null,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<VoucherHistoryController>(
        builder: (context, controller, child) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final rows = controller.rows;
          if (rows.isEmpty) {
            return Center(
              child: AppText(
                text: 'No voucher history found',
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            );
          }

          return Column(
            children: [
              _buildSummary(controller, width, height),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.all(width * 0.04),
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => SizedBox(height: height * 0.012),
                  itemBuilder: (context, index) => _buildCard(rows[index], width, height),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummary(VoucherHistoryController controller, double width, double height) {
    return Container(
      margin: EdgeInsets.fromLTRB(width * 0.04, height * 0.01, width * 0.04, height * 0.006),
      padding: EdgeInsets.symmetric(horizontal: width * 0.04, vertical: height * 0.014),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryCell('Total Payment', controller.totalPaymentAmount, Colors.redAccent),
          ),
          Container(width: 1, height: 32, color: Colors.grey.shade300),
          Expanded(
            child: _summaryCell('Total Receipt', controller.totalReceiptAmount, Colors.green),
          ),
        ],
      ),
    );
  }

  Widget _summaryCell(String title, num value, Color color) {
    return Column(
      children: [
        AppText(text: title, style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey)),
        const SizedBox(height: 4),
        AppText(text: '₹${_amount(value)}', style: appTextStyle(15, FontWeight.w700, color)),
      ],
    );
  }

  Widget _buildCard(VoucherHistoryRow row, double width, double height) {
    final firstEntry = row.entries != null && row.entries!.isNotEmpty ? row.entries!.first : null;

    return Container(
      padding: EdgeInsets.all(width * 0.035),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (row.voucherType == 'ReceiptVoucher' ? Colors.green : Colors.orange)
                      .withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: AppText(
                  text: row.voucherType ?? '-',
                  style: appTextStyle(
                    11,
                    FontWeight.w600,
                    row.voucherType == 'ReceiptVoucher' ? Colors.green : Colors.orange,
                  ),
                ),
              ),
              const Spacer(),
              AppText(
                text: row.voucherNo ?? '-',
                style: appTextStyle(14, FontWeight.w700, AppColors.primaryTextColor),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _confirmDeleteVoucher(row),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.01),
          AppText(
            text: firstEntry?.ledgerName ?? '-',
            style: appTextStyle(14, FontWeight.w700, AppColors.primaryTextColor),
          ),
          SizedBox(height: height * 0.003),
          AppText(
            text: '₹${_amount(firstEntry?.amount ?? row.totalAmount ?? 0)}',
            style: appTextStyle(16, FontWeight.w800, AppColors.primaryBlueColor),
          ),
          SizedBox(height: height * 0.01),
          Row(
            children: [
              Expanded(
                child: _buildMetaItem(
                  icon: Icons.calendar_month,
                  text: _formatDate(row.voucherDate),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetaItem(
                  icon: Icons.account_tree_outlined,
                  text: row.branchName ?? '-',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetaItem(
                  icon: Icons.payments_outlined,
                  text: row.paymentMethod ?? '-',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaItem({required IconData icon, required String text}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 14, color: AppColors.mediumGrey),
        const SizedBox(width: 4),
        Expanded(
          child: AppText(
            text: text,
            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) return '-';
    try {
      return DateFormat('dd/MM/yyyy').format(DateTime.parse(value));
    } catch (_) {
      return value;
    }
  }

  String _amount(num value) => NumberFormat('#,##0.00').format(value);
}
