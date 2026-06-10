import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/reports_screens/accounts_report_screen/controller/accounts_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/accounts_report_screen/model/bill_fifo_settlement_model.dart';
import 'package:accounting_flutter/views/reports_screens/accounts_report_screen/model/voucher_report_model.dart';
import 'package:accounting_flutter/views/reports_screens/accounts_report_screen/ui/accounts_filter_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class AccountsReportScreen extends StatefulWidget {
  const AccountsReportScreen({super.key});

  @override
  State<AccountsReportScreen> createState() => _AccountsReportScreenState();
}

class _AccountsReportScreenState extends State<AccountsReportScreen> {
  final _numFmt = NumberFormat('#,##,##0.00');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AccountsReportController>().resetAll();
    });
  }

  Future<void> _showFilterDialog({bool isInitial = false}) async {
    final controller = context.read<AccountsReportController>();

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      isDismissible: !isInitial,
      enableDrag: !isInitial,
      backgroundColor: Colors.transparent,
      builder: (context) => AccountsFilterDialog(
        isInitial: isInitial,
        selectedReportType: controller.selectedReportType,
        initialFromDate: controller.fromDate,
        initialToDate: controller.toDate,
        initialCustomerName: controller.customerName,
        initialCustomerId: controller.customerId,
        initialBranchId: controller.branchId,
        initialSaleType: controller.saleType ?? 'all',
        initialVoucherType: controller.voucherType,
        initialLedgerId: controller.ledgerId,
        initialLedgerName: controller.ledgerName,
      ),
    );

    if (result != null) {
      if (result['reset'] == true) {
        controller.resetFilters();
        controller.clearData();
        return;
      }
      controller.setFilters(
        fromDate: result['fromDate'],
        toDate: result['toDate'],
        customerId: result['customerId'],
        customerName: result['customerName'],
        branchId: result['branchId'],
        saleType: result['saleType'],
        voucherType: result['voucherType'],
        ledgerId: result['ledgerId'],
        ledgerName: result['ledgerName'],
      );
      controller.fetchReportData(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    final bool isTablet = size.shortestSide >= 600;
    final double hPad = isTablet ? 24.0 : width * 0.04;
    final double iconSize = isTablet ? 22.0 : height * 0.023;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Accounts Report',
        showBackButton: true,
        actions: [
          Consumer<AccountsReportController>(
            builder: (context, controller, child) {
              if (controller.selectedReportType == null) {
                return const SizedBox.shrink();
              }

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (controller.hasData)
                    GestureDetector(
                      onTap: () => controller.exportToExcel(context: context),
                      child: Container(
                        padding: EdgeInsets.all(
                          isTablet ? 10.0 : width * 0.02,
                        ),
                        margin: EdgeInsets.only(
                          right: isTablet ? 10.0 : width * 0.02,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.green, width: 1),
                        ),
                        child: Icon(
                          Icons.download_rounded,
                          size: iconSize,
                          color: AppColors.green,
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: () => _showFilterDialog(),
                    child: Container(
                      padding: EdgeInsets.all(isTablet ? 10.0 : width * 0.02),
                      decoration: BoxDecoration(
                        color: controller.hasActiveFilters
                            ? AppColors.primaryBlueColor.withOpacity(0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: controller.hasActiveFilters
                            ? Border.all(
                                color: AppColors.primaryBlueColor,
                                width: 1,
                              )
                            : null,
                      ),
                      child: Image.asset(
                        AppAssets.filter,
                        height: iconSize,
                        color: controller.hasActiveFilters
                            ? AppColors.primaryBlueColor
                            : null,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Consumer<AccountsReportController>(
        builder: (context, controller, child) {
          return Column(
            children: [
              // Report Type Dropdown
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: hPad,
                  vertical: isTablet ? 14.0 : height * 0.015,
                ),
                child: Container(
                  height: isTablet ? 56.0 : height * 0.06,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.whiteColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!, width: 1),
                  ),
                  child: DropdownButton<String>(
                    value: controller.selectedReportType,
                    isExpanded: true,
                    underline: const SizedBox(),
                    hint: const Text('Select Report Type'),
                    dropdownColor: AppColors.whiteColor,
                    iconEnabledColor: AppColors.primaryTextColor,
                    style: appTextStyle(
                      14,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    items: controller.reportTypes.map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        controller.setReportType(newValue);
                        _showFilterDialog(isInitial: true);
                      }
                    },
                  ),
                ),
              ),

              if (controller.selectedReportType != null) ...[
                _buildSummaryHeader(height, width, controller, isTablet, hPad),
                if (controller.hasActiveFilters)
                  _buildFilterIndicator(
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  ),
                _buildTableHeader(width, isTablet, hPad, controller),
              ],

              Expanded(
                child: controller.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildContent(height, width, controller, isTablet, hPad),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryHeader(
    double height,
    double width,
    AccountsReportController controller,
    bool isTablet,
    double hPad,
  ) {
    if (controller.selectedReportType == 'Voucher Report') {
      final report = controller.voucherReportData;
      final count = controller.voucherRows.length;
      final totalPayment = report?.totalPaymentAmount ?? 0;
      final totalReceipt = report?.totalReceiptAmount ?? 0;

      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: hPad,
          vertical: isTablet ? 14.0 : height * 0.015,
        ),
        decoration: BoxDecoration(
          color: AppColors.primaryBlueColor.withOpacity(0.05),
          border: Border(
            bottom: BorderSide(color: AppColors.borderColor, width: 1),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    height: height * 0.05,
                    width: width * 0.11,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Image.asset(
                        AppAssets.reportIcon,
                        height: width * 0.05,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                  ),
                  SizedBox(width: width * 0.03),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: (report?.ledgerName?.isNotEmpty == true)
                              ? report!.ledgerName!
                              : (controller.ledgerName ?? 'Voucher Report'),
                          style: appTextStyle(
                            15,
                            FontWeight.w700,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        SizedBox(height: height * 0.003),
                        AppText(
                          text: '$count Record(s)',
                          style: appTextStyle(
                            12,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                _buildTotalChip(
                  label: 'Payment',
                  amount: totalPayment,
                  color: Colors.orange,
                  width: width,
                  height: height,
                ),
                SizedBox(width: width * 0.02),
                _buildTotalChip(
                  label: 'Receipt',
                  amount: totalReceipt,
                  color: AppColors.green,
                  width: width,
                  height: height,
                ),
              ],
            ),
          ],
        ),
      );
    }

    final data = controller.billFifoData;
    final count = controller.billFifoRows.length;
    final totalDebit = data?.totalDebit ?? 0;
    final totalUnsettled = data?.totalUnsettled ?? 0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: hPad,
        vertical: isTablet ? 14.0 : height * 0.015,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.05),
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  height: height * 0.05,
                  width: width * 0.11,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Image.asset(
                      AppAssets.reportIcon,
                      height: width * 0.05,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                SizedBox(width: width * 0.03),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: data?.partyName != null && data!.partyName!.isNotEmpty
                            ? data.partyName!
                            : (controller.selectedReportType ?? ''),
                        style: appTextStyle(
                          15,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text: '$count Record(s)',
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              _buildTotalChip(
                label: 'Debit',
                amount: totalDebit,
                color: AppColors.green,
                width: width,
                height: height,
              ),
              SizedBox(width: width * 0.02),
              _buildTotalChip(
                label: 'Unsettled',
                amount: totalUnsettled,
                color: Colors.orange,
                width: width,
                height: height,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalChip({
    required String label,
    required num amount,
    required Color color,
    required double width,
    required double height,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.025,
        vertical: height * 0.008,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AppText(
            text: label,
            style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
          ),
          AppText(
            text: '₹${_numFmt.format(amount)}',
            style: appTextStyle(14, FontWeight.w700, color),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterIndicator(
    double height,
    double width,
    AccountsReportController controller,
    bool isTablet,
    double hPad,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: hPad,
        vertical: isTablet ? 10.0 : height * 0.01,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.05),
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.03,
              vertical: height * 0.006,
            ),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primaryBlueColor, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.date_range,
                  color: AppColors.primaryBlueColor,
                  size: 14,
                ),
                SizedBox(width: width * 0.01),
                AppText(
                  text:
                      '${_formatDateShort(controller.fromDate)} - ${_formatDateShort(controller.toDate)}',
                  style: appTextStyle(
                    11,
                    FontWeight.w600,
                    AppColors.primaryBlueColor,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: width * 0.02),
          GestureDetector(
            onTap: () {
              controller.resetFilters();
              controller.clearData();
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.03,
                vertical: height * 0.006,
              ),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.close, color: Colors.grey, size: 12),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: 'Clear',
                    style: appTextStyle(11, FontWeight.w500, Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          AppText(
            text: controller.selectedReportType == 'Voucher Report'
                ? '${controller.voucherRows.length} results'
                : '${controller.billFifoRows.length} results',
            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader(
    double width,
    bool isTablet,
    double hPad,
    AccountsReportController controller,
  ) {
    if (controller.selectedReportType == 'Voucher Report') {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: hPad,
          vertical: isTablet ? 14.0 : width * 0.025,
        ),
        decoration: BoxDecoration(
          color: AppColors.lightGrey,
          border: Border(
            bottom: BorderSide(color: AppColors.borderColor, width: 1),
          ),
        ),
        child: Row(
          children: [
            _headerCell('Voucher No', flex: 3, width: width),
            _headerCell('Date', flex: 3, width: width),
            _headerCell('Ledger', flex: 3, width: width),
            _headerCell('Amount', flex: 3, width: width, align: TextAlign.right),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: hPad,
        vertical: isTablet ? 14.0 : width * 0.025,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          _headerCell('Vch Type', flex: 2, width: width),
          _headerCell('Date', flex: 3, width: width),
          _headerCell('Bill No', flex: 2, width: width),
          _headerCell('Unsettled', flex: 3, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  Widget _headerCell(
    String text, {
    required int flex,
    required double width,
    TextAlign align = TextAlign.left,
  }) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: width * 0.028,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryTextColor,
        ),
      ),
    );
  }

  Widget _buildContent(
    double height,
    double width,
    AccountsReportController controller,
    bool isTablet,
    double hPad,
  ) {
    if (controller.selectedReportType == null) {
      return _buildEmptyState(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Select a Report Type',
        subtitle: 'Choose a report type from the dropdown above to get started',
      );
    }

    if (controller.billFifoRows.isEmpty) {
      if (controller.selectedReportType == 'Voucher Report' &&
          controller.voucherRows.isNotEmpty) {
        return ListView.builder(
          padding: EdgeInsets.symmetric(
            vertical: height * 0.01,
          ),
          itemCount: controller.voucherRows.length,
          itemBuilder: (context, index) {
            final row = controller.voucherRows[index];
            final isExpanded = controller.expandedIndex == index;
            return _buildVoucherRowCard(
              row,
              index,
              isExpanded,
              controller,
              width,
              height,
              isTablet,
            );
          },
        );
      }

      return _buildEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'No Data Found',
        subtitle: 'Apply filters to load report data',
      );
    }

    if (controller.selectedReportType == 'Voucher Report') {
      return ListView.builder(
        padding: EdgeInsets.symmetric(
          horizontal: hPad,
          vertical: height * 0.01,
        ),
        itemCount: controller.voucherRows.length,
        itemBuilder: (context, index) {
          final row = controller.voucherRows[index];
          final isExpanded = controller.expandedIndex == index;
          return _buildVoucherRowCard(
            row,
            index,
            isExpanded,
            controller,
            width,
            height,
            isTablet,
          );
        },
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: hPad,
        vertical: height * 0.01,
      ),
      itemCount: controller.billFifoRows.length,
      itemBuilder: (context, index) {
        final row = controller.billFifoRows[index];
        final isExpanded = controller.expandedIndex == index;
        return _buildRowCard(row, index, isExpanded, controller, width, height, isTablet);
      },
    );
  }

  Widget _buildRowCard(
    BillFifoRow row,
    int index,
    bool isExpanded,
    AccountsReportController controller,
    double width,
    double height,
    bool isTablet,
  ) {
    DateTime? parsedDate;
    try {
      if (row.vchDate != null) parsedDate = DateTime.parse(row.vchDate!);
    } catch (_) {}

    final dateStr = parsedDate != null
        ? DateFormat('dd MMM yy').format(parsedDate)
        : (row.vchDate ?? '-');

    final vchType = row.vchType ?? '-';
    final billNo = row.billNo ?? '-';
    final unsettled = row.unsettledAmount ?? 0;

    final isDebitType = vchType.toLowerCase() == 'sale';
    final typeColor = isDebitType ? AppColors.primaryBlueColor : AppColors.green;

    return GestureDetector(
      onTap: () => controller.toggleExpandedIndex(index),
      child: Container(
        margin: EdgeInsets.only(bottom: height * 0.008),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isExpanded
                ? AppColors.primaryBlueColor
                : AppColors.borderColor,
            width: isExpanded ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Main row
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.04,
                vertical: isTablet ? 14.0 : height * 0.013,
              ),
              child: Row(
                children: [
                  // Vch Type
                  Expanded(
                    flex: 2,
                    child: Text(
                      vchType.toUpperCase(),
                      style: TextStyle(
                        fontSize: width * 0.025,
                        fontWeight: FontWeight.w600,
                        color: typeColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Date
                  Expanded(
                    flex: 3,
                    child: AppText(
                      text: dateStr,
                      style: appTextStyle(
                        width * 0.028,
                        FontWeight.w500,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  // Bill No
                  Expanded(
                    flex: 2,
                    child: AppText(
                      text: billNo,
                      style: appTextStyle(
                        width * 0.028,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  // Unsettled
                  Expanded(
                    flex: 3,
                    child: AppText(
                      text: '₹${_numFmt.format(unsettled)}',
                      style: appTextStyle(
                        width * 0.03,
                        FontWeight.w700,
                        unsettled > 0 ? Colors.orange : AppColors.green,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  SizedBox(width: width * 0.01),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.mediumGrey,
                    size: width * 0.05,
                  ),
                ],
              ),
            ),

            // Expansion details
            if (isExpanded) ...[
              Divider(
                height: 1,
                color: AppColors.borderColor,
                indent: width * 0.04,
                endIndent: width * 0.04,
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.04,
                  vertical: isTablet ? 14.0 : height * 0.013,
                ),
                child: Column(
                  children: [
                    if (row.party != null && row.party!.isNotEmpty)
                      _buildDetailRow(
                        'Party',
                        row.party!,
                        width,
                        height,
                        isHighlight: true,
                      ),
                    if (row.area != null && row.area!.isNotEmpty)
                      _buildDetailRow('Area', row.area!, width, height),
                    _buildDetailRow(
                      'Bill Ageing',
                      '${row.billAgeing ?? 0} days',
                      width,
                      height,
                    ),
                    _buildDetailRow(
                      'Credit Days',
                      '${row.creditDays ?? 0} days',
                      width,
                      height,
                    ),
                    _buildDetailRow(
                      'Delay Days',
                      '${row.delayDays ?? 0} days',
                      width,
                      height,
                      valueColor: (row.delayDays ?? 0) > 0 ? Colors.red : null,
                    ),
                    const SizedBox(height: 6),
                    _buildAmountSection(row, width, height),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVoucherRowCard(
    VoucherReportRow row,
    int index,
    bool isExpanded,
    AccountsReportController controller,
    double width,
    double height,
    bool isTablet,
  ) {
    DateTime? parsedDate;
    try {
      if (row.voucherDate != null) parsedDate = DateTime.parse(row.voucherDate!);
    } catch (_) {}

    final dateStr = parsedDate != null
        ? DateFormat('dd MMM yy').format(parsedDate)
        : (row.voucherDate ?? '-');

    final type = row.voucherType ?? '-';
    final voucherNo = row.voucherNo ?? '-';
    final ledgerName = row.entries.isNotEmpty
        ? (row.entries.first.ledgerName ?? '-')
        : '-';

    return Column(
      children: [
        InkWell(
          onTap: () => controller.toggleExpandedIndex(index),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.03,
              vertical: height * 0.012,
            ),
            decoration: BoxDecoration(
              color: isExpanded
                  ? AppColors.primaryBlueColor.withOpacity(0.03)
                  : AppColors.whiteColor,
              border: Border(
                bottom: BorderSide(
                  color: AppColors.borderColor.withOpacity(0.5),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: voucherNo,
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: dateStr,
                    style: appTextStyle(
                      isTablet ? 12.0 : 10.0,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: ledgerName,
                    style: appTextStyle(
                      isTablet ? 12.0 : 10.0,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: '₹${_numFmt.format(row.totalAmount ?? 0)}',
                    style: appTextStyle(
                      isTablet ? 12.0 : 10.0,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isExpanded)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(width * 0.03),
            decoration: BoxDecoration(
              color: AppColors.lightGrey.withOpacity(0.5),
              border: Border(
                bottom: BorderSide(color: AppColors.borderColor, width: 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _voucherDetailItem('Type', type, width),
                    _voucherDetailItem('Payment Method', row.paymentMethod ?? '-', width),
                    _voucherDetailItem('Branch', row.branchName ?? '-', width),
                  ],
                ),
                if ((row.remarks ?? '').isNotEmpty) ...[
                  SizedBox(height: height * 0.012),
                  Row(
                    children: [
                      _voucherDetailItem('Remarks', row.remarks!, width),
                    ],
                  ),
                ],
                if (row.entries.isNotEmpty) ...[
                  SizedBox(height: height * 0.012),
                  AppText(
                    text: 'Entries',
                    style: appTextStyle(isTablet ? 12 : 11, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  SizedBox(height: height * 0.006),
                  ...row.entries.map(
                    (e) => Padding(
                      padding: EdgeInsets.only(bottom: height * 0.006),
                      child: Row(
                        children: [
                          _voucherDetailItem(
                            e.ledgerName ?? '-',
                            '₹${_numFmt.format(e.amount ?? 0)}',
                            width,
                            valueColor: AppColors.primaryBlueColor,
                          ),
                          if ((e.narration ?? '').isNotEmpty)
                            _voucherDetailItem('Narration', e.narration!, width),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _voucherDetailItem(String label, String value, double width, {Color? valueColor}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: label,
            style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
          ),
          const SizedBox(height: 2),
          AppText(
            text: value,
            style: appTextStyle(
              12,
              valueColor != null ? FontWeight.w700 : FontWeight.w600,
              valueColor ?? AppColors.primaryTextColor,
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value,
    double width,
    double height, {
    bool isHighlight = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: height * 0.006),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppText(
            text: label,
            style: appTextStyle(
              width * 0.03,
              FontWeight.w500,
              AppColors.mediumGrey,
            ),
          ),
          Flexible(
            child: AppText(
              text: value,
              style: appTextStyle(
                width * 0.03,
                isHighlight ? FontWeight.w700 : FontWeight.w600,
                valueColor ?? AppColors.primaryTextColor,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountSection(BillFifoRow row, double width, double height) {
    return Container(
      padding: EdgeInsets.all(width * 0.03),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildAmountTile(
                  'Debit',
                  row.amountD ?? 0,
                  AppColors.primaryBlueColor,
                  width,
                ),
              ),
              SizedBox(width: width * 0.03),
              Expanded(
                child: _buildAmountTile(
                  'Credit',
                  row.amountC ?? 0,
                  AppColors.green,
                  width,
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.008),
          Row(
            children: [
              Expanded(
                child: _buildAmountTile(
                  'Settled',
                  row.settledAmount ?? 0,
                  AppColors.green,
                  width,
                ),
              ),
              SizedBox(width: width * 0.03),
              Expanded(
                child: _buildAmountTile(
                  'Unsettled',
                  row.unsettledAmount ?? 0,
                  Colors.orange,
                  width,
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.008),
          _buildAmountTile(
            'Ledger Balance',
            row.ledgerBalance ?? 0,
            AppColors.primaryTextColor,
            width,
            fullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildAmountTile(
    String label,
    num amount,
    Color color,
    double width, {
    bool fullWidth = false,
  }) {
    final Widget tile = Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.025,
        vertical: width * 0.015,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: label,
            style: appTextStyle(
              width * 0.025,
              FontWeight.w500,
              AppColors.mediumGrey,
            ),
          ),
          const SizedBox(height: 2),
          AppText(
            text: '₹${_numFmt.format(amount)}',
            style: appTextStyle(width * 0.03, FontWeight.w700, color),
          ),
        ],
      ),
    );

    if (fullWidth) return tile;
    return tile;
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: AppColors.primaryBlueColor),
            ),
            const SizedBox(height: 20),
            AppText(
              text: title,
              style: appTextStyle(18, FontWeight.w700, AppColors.primaryTextColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            AppText(
              text: subtitle,
              style: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateShort(DateTime? date) {
    if (date == null) return 'N/A';
    return DateFormat('dd MMM').format(date);
  }
}
