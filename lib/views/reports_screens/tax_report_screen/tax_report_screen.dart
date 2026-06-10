import 'package:accounting_flutter/model/response_model/master_reponse_model/gstr1_report_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/reports_screens/tax_report_screen/controller/tax_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/tax_report_screen/widgets/tax_filter_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class TaxReportScreen extends StatefulWidget {
  const TaxReportScreen({super.key});

  @override
  State<TaxReportScreen> createState() => _TaxReportScreenState();
}

class _TaxReportScreenState extends State<TaxReportScreen> {
  @override
  void initState() {
    super.initState();
    // Reset all data when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaxReportController>().resetAll();
    });
  }

  Future<void> _showFilterDialog({bool isInitial = false}) async {
    final controller = context.read<TaxReportController>();
    // Only show vendor filter for Purchase Register (not for Purchase Tax Split)
    final showVendorFilter =
        controller.selectedReportType == 'Purchase Register';
    // Only show customer filter for Sales Register (not for Tax Split reports)
    final showCustomerFilter =
        controller.selectedReportType == 'Sales Register';
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      isDismissible: !isInitial,
      enableDrag: !isInitial,
      backgroundColor: Colors.transparent,
      builder: (context) => TaxFilterDialog(
        isInitial: isInitial,
        initialFromDate: controller.fromDate,
        initialToDate: controller.toDate,
        initialPartyName: controller.customerName,
        initialCustomerId: controller.customerId,
        initialVendorName: controller.vendorName,
        initialVendorId: controller.vendorId,
        initialBranchId: controller.branchId,
        showVendorFilter: showVendorFilter,
        showCustomerFilter: showCustomerFilter,
        showSaleTypeFilter:
            controller.selectedReportType == 'Sales Tax Split Summary Report' ||
            controller.selectedReportType == 'GSTR1',
        initialSaleType: controller.selectedSaleType ?? 'all',
        showBillTypeFilter: controller.selectedReportType == 'GSTR1',
        initialBillType: controller.selectedBillType,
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
        customerName: result['partyName'],
        vendorId: result['vendorId'],
        vendorName: result['vendorName'],
        branchId: result['branchId'],
        saleType: result['saleType'],
        billType: result['billType'],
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
        title: 'Tax Report',
        showBackButton: true,
        actions: [
          Consumer<TaxReportController>(
            builder: (context, controller, child) {
              // Only show icons after report type is selected and has data
              if (controller.selectedReportType == null) {
                return const SizedBox.shrink();
              }

              // Check if there is data to export
              final hasData = _hasReportData(controller);

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Download/Export button
                  if (hasData)
                    GestureDetector(
                      onTap: () => controller.exportToExcel(context: context),
                      child: Container(
                        padding: EdgeInsets.all(isTablet ? 10.0 : width * 0.02),
                        margin: EdgeInsets.only(right: isTablet ? 10.0 : width * 0.02),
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
                  // Filter button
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
      body: Consumer<TaxReportController>(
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
                  padding: EdgeInsets.symmetric(horizontal: isTablet ? 20.0 : 16),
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
                        // Show filter dialog when report type is selected
                        _showFilterDialog(isInitial: true);
                      }
                    },
                  ),
                ),
              ),

              // Only show summary, filters and table when a report type is selected
              if (controller.selectedReportType != null) ...[
                // Summary Header
                _buildSummaryHeader(height, width, controller, isTablet, hPad),

                // Filter indicator
                if (controller.hasActiveFilters)
                  _buildFilterIndicator(height, width, controller, isTablet, hPad),

                // Table Header
                _buildTableHeader(width, controller, isTablet, hPad),
              ],

              // Content List
              Expanded(
                child: controller.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildReportContent(height, width, controller, isTablet, hPad),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _hasReportData(TaxReportController controller) {
    switch (controller.selectedReportType) {
      case 'Sales Register':
        return controller.salesRegisterList.isNotEmpty;
      case 'Purchase Register':
        return controller.purchaseRegisterList.isNotEmpty;
      case 'Sales Tax Split Report':
        return controller.salesTaxSplitList.isNotEmpty;
      case 'Purchase Tax Split Report':
        return controller.purchaseTaxSplitList.isNotEmpty;
      case 'Sales Tax Split Summary Report':
        return controller.salesTaxSplitSummaryList.isNotEmpty;
      case 'GSTR1':
        return controller.gstr1List.isNotEmpty;
      default:
        return false;
    }
  }

  Widget _buildSummaryHeader(
    double height,
    double width,
    TaxReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isSalesRegister = controller.selectedReportType == 'Sales Register';
    final isPurchaseRegister =
        controller.selectedReportType == 'Purchase Register';
    final isSalesTaxSplit =
        controller.selectedReportType == 'Sales Tax Split Report';
    final isSalesTaxSplitSummary =
        controller.selectedReportType == 'Sales Tax Split Summary Report';
    final isGstr1 = controller.selectedReportType == 'GSTR1';

    // Get totals based on report type
    num totalAmount = 0;
    num totalTaxAmount = 0;
    int count = 0;

    if (isSalesRegister) {
      totalAmount = controller.salesRegisterTotals?.totalAmount ?? 0;
      totalTaxAmount = controller.salesRegisterTotals?.totalTaxAmount ?? 0;
      count = controller.salesRegisterList.length;
    } else if (isPurchaseRegister) {
      totalAmount = controller.purchaseRegisterTotals?.totalAmount ?? 0;
      totalTaxAmount = controller.purchaseRegisterTotals?.totalTaxAmount ?? 0;
      count = controller.purchaseRegisterList.length;
    } else if (isSalesTaxSplit) {
      totalAmount = controller.salesTaxSplitTotals?.totalAmount ?? 0;
      totalTaxAmount = controller.salesTaxSplitTotals?.totalTaxAmount ?? 0;
      count = controller.salesTaxSplitList.length;
    } else if (isSalesTaxSplitSummary) {
      totalAmount = controller.salesTaxSplitSummaryTotal?.totalAmount ?? 0;
      totalTaxAmount = controller.salesTaxSplitSummaryTotal?.totalGst ?? 0;
      count = controller.salesTaxSplitSummaryList.length;
    } else if (isGstr1) {
      for (final d in controller.gstr1List) {
        totalAmount += d.invoiceValue ?? d.totalValue ?? 0;
        totalTaxAmount += d.totalTaxAmt ?? 0;
      }
      count = controller.gstr1List.length;
    } else {
      totalAmount = controller.purchaseTaxSplitTotals?.totalAmount ?? 0;
      totalTaxAmount = controller.purchaseTaxSplitTotals?.totalTaxAmount ?? 0;
      count = controller.purchaseTaxSplitList.length;
    }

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
                        text: controller.selectedReportType ?? '',
                        style: appTextStyle(
                          16,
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
          // Total Amount display
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.025,
                  vertical: height * 0.008,
                ),
                decoration: BoxDecoration(
                  color: AppColors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppText(
                      text: 'Total',
                      style: appTextStyle(
                        10,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    AppText(
                      text:
                          '₹${NumberFormat('#,##,##0.00').format(totalAmount)}',
                      style: appTextStyle(14, FontWeight.w700, AppColors.green),
                    ),
                  ],
                ),
              ),
              SizedBox(width: width * 0.02),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.025,
                  vertical: height * 0.008,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppText(
                      text: 'Tax',
                      style: appTextStyle(
                        10,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    AppText(
                      text:
                          '₹${NumberFormat('#,##,##0.00').format(totalTaxAmount)}',
                      style: appTextStyle(
                        14,
                        FontWeight.w700,
                        AppColors.primaryBlueColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterIndicator(
    double height,
    double width,
    TaxReportController controller,
    bool isTablet,
    double hPad,
  ) {
    // Get count based on report type
    final count = controller.selectedReportType == 'Sales Register'
        ? controller.salesRegisterList.length
        : controller.selectedReportType == 'Purchase Register'
        ? controller.purchaseRegisterList.length
        : controller.selectedReportType == 'Sales Tax Split Report'
        ? controller.salesTaxSplitList.length
        : controller.selectedReportType == 'Sales Tax Split Summary Report'
        ? controller.salesTaxSplitSummaryList.length
        : controller.selectedReportType == 'GSTR1'
        ? controller.gstr1List.length
        : controller.purchaseTaxSplitList.length;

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
                  Icon(Icons.close, color: Colors.grey, size: 12),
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
            text: '$count results',
            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader(double width, TaxReportController controller, bool isTablet, double hPad) {
    final isSalesSummary =
        controller.selectedReportType == 'Sales Tax Split Summary Report';

    if (isSalesSummary) {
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
            _headerCell('Date', flex: 2, width: width),
            _headerCell('Invoice No', flex: 2, width: width),
            _headerCell('Invoice Type', flex: 3, width: width),
          ],
        ),
      );
    }

    final isGstr1 = controller.selectedReportType == 'GSTR1';
    if (isGstr1) {
      final billType = controller.selectedBillType;
      final isHsn = billType.startsWith('HSN');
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
            if (isHsn) ...[
              _headerCell('HSN', flex: 2, width: width),
              _headerCell('Description', flex: 4, width: width),
              _headerCell('UQC', flex: 2, width: width),
            ] else ...[
              _headerCell(billType == 'B2B' ? 'Receiver' : 'Customer', flex: 3, width: width),
              _headerCell('Invoice No', flex: 2, width: width),
              _headerCell('Date', flex: 2, width: width),
              _headerCell('Value', flex: 2, width: width, align: TextAlign.right),
            ],
          ],
        ),
      );
    }

    final isTaxSplit =
        controller.selectedReportType?.contains('Tax Split') ?? false;

    if (isTaxSplit) {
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
            _headerCell('Date', flex: 2, width: width),
            _headerCell('Invoice', flex: 2, width: width),
            _headerCell('Party', flex: 3, width: width),
            _headerCell('Total', flex: 2, width: width, align: TextAlign.right),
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
          _headerCell('Date', flex: 2, width: width),
          _headerCell('Invoice', flex: 2, width: width),
          _headerCell('Party', flex: 3, width: width),
          _headerCell('Total', flex: 2, width: width, align: TextAlign.right),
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
      child: AppText(
        text: text,
        style: appTextStyle(11, FontWeight.w600, AppColors.mediumGrey),
        textAlign: align,
      ),
    );
  }

  Widget _buildReportContent(
    double height,
    double width,
    TaxReportController controller,
    bool isTablet,
    double hPad,
  ) {
    switch (controller.selectedReportType) {
      case 'Sales Register':
        return controller.salesRegisterList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.salesRegisterList.length,
                itemBuilder: (context, index) {
                  return _buildRegisterRow(
                    controller.salesRegisterList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      case 'Purchase Register':
        return controller.purchaseRegisterList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.purchaseRegisterList.length,
                itemBuilder: (context, index) {
                  return _buildRegisterRow(
                    controller.purchaseRegisterList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      case 'Sales Tax Split Report':
        return controller.salesTaxSplitList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.salesTaxSplitList.length,
                itemBuilder: (context, index) {
                  return _buildTaxSplitRow(
                    controller.salesTaxSplitList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      case 'Purchase Tax Split Report':
        return controller.purchaseTaxSplitList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.purchaseTaxSplitList.length,
                itemBuilder: (context, index) {
                  return _buildTaxSplitRow(
                    controller.purchaseTaxSplitList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      case 'Sales Tax Split Summary Report':
        return controller.salesTaxSplitSummaryList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.salesTaxSplitSummaryList.length,
                itemBuilder: (context, index) {
                  return _buildSalesTaxSplitSummaryRow(
                    controller.salesTaxSplitSummaryList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      case 'GSTR1':
        return controller.gstr1List.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.gstr1List.length,
                itemBuilder: (context, index) {
                  return _buildGstr1Row(
                    controller.gstr1List[index],
                    controller.selectedBillType,
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      default:
        return _buildEmptyState(height, width, controller);
    }
  }

  Widget _buildRegisterRow(
    dynamic item,
    int index,
    double height,
    double width,
    TaxReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;

    // Format date
    String formattedDate = 'N/A';
    if (item.invoiceDate != null) {
      try {
        final date = DateTime.parse(item.invoiceDate!);
        formattedDate =
            '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
      } catch (_) {
        formattedDate = item.invoiceDate ?? 'N/A';
      }
    }

    return Column(
      children: [
        // Main Row
        InkWell(
          onTap: () {
            controller.toggleExpandedIndex(index);
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.03,
              vertical: height * 0.012,
            ),
            decoration: BoxDecoration(
              color: isExpanded
                  ? AppColors.primaryBlueColor.withOpacity(0.05)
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
                // Date
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: formattedDate,
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                // Invoice
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: (item.invoiceNo?.isEmpty ?? true)
                        ? 'N/A'
                        : item.invoiceNo!,
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                // Party
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: (item.party?.isEmpty ?? true) ? 'N/A' : item.party!,
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Total
                Expanded(
                  flex: 2,
                  child: AppText(
                    text:
                        '₹${NumberFormat('#,##,##0').format(item.totalAmount ?? 0)}',
                    style: appTextStyle(12, FontWeight.w700, AppColors.green),
                    textAlign: TextAlign.right,
                  ),
                ),
                // Expand icon
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.mediumGrey,
                  size: 20,
                ),
              ],
            ),
          ),
        ),

        // Expanded Details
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
                    _detailItem(
                      'GSTIN',
                      (item.gstin?.isEmpty ?? true) ? 'N/A' : item.gstin!,
                      width,
                    ),
                    _detailItem(
                      'Ref No',
                      (item.refNo?.isEmpty ?? true) ? 'N/A' : item.refNo!,
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.01),
                Row(
                  children: [
                    _detailItem(
                      'Taxable Amount',
                      '₹${NumberFormat('#,##,##0.00').format(item.taxableAmount ?? 0)}',
                      width,
                    ),
                    _detailItem(
                      'Tax Amount',
                      '₹${NumberFormat('#,##,##0.00').format(item.taxAmount ?? 0)}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.01),
                Row(
                  children: [
                    _detailItem(
                      'Total Amount',
                      '₹${NumberFormat('#,##,##0.00').format(item.totalAmount ?? 0)}',
                      width,
                      valueColor: AppColors.green,
                    ),
                    _detailItem(
                      'Narration',
                      (item.narration?.isEmpty ?? true)
                          ? 'N/A'
                          : item.narration!,
                      width,
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTaxSplitRow(
    dynamic item,
    int index,
    double height,
    double width,
    TaxReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;

    // Format date
    String formattedDate = 'N/A';
    if (item.invoiceDate != null) {
      try {
        final date = DateTime.parse(item.invoiceDate!);
        formattedDate =
            '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
      } catch (_) {
        formattedDate = item.invoiceDate ?? 'N/A';
      }
    }

    return Column(
      children: [
        // Main Row
        InkWell(
          onTap: () {
            controller.toggleExpandedIndex(index);
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.03,
              vertical: height * 0.012,
            ),
            decoration: BoxDecoration(
              color: isExpanded
                  ? AppColors.primaryBlueColor.withOpacity(0.05)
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
                // Date
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: formattedDate,
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                // Invoice
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: (item.invoiceNo?.isEmpty ?? true)
                        ? 'N/A'
                        : item.invoiceNo!,
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                // Party
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: (item.party?.isEmpty ?? true) ? 'N/A' : item.party!,
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Total
                Expanded(
                  flex: 2,
                  child: AppText(
                    text:
                        '₹${NumberFormat('#,##,##0').format(item.total ?? 0)}',
                    style: appTextStyle(12, FontWeight.w700, AppColors.green),
                    textAlign: TextAlign.right,
                  ),
                ),
                // Expand icon
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.mediumGrey,
                  size: 20,
                ),
              ],
            ),
          ),
        ),

        // Expanded Details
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
                // Invoice Info
                Row(
                  children: [
                    _detailItem(
                      'Invoice Type',
                      (item.invoiceType?.isEmpty ?? true)
                          ? 'N/A'
                          : item.invoiceType!,
                      width,
                    ),
                    _detailItem(
                      'MOP',
                      (item.mop?.isEmpty ?? true) ? 'N/A' : item.mop!,
                      width,
                    ),
                    _detailItem(
                      'GSTIN',
                      (item.gstin?.isEmpty ?? true) ? 'N/A' : item.gstin!,
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.015),
                // Tax Slabs Header
                AppText(
                  text: 'Tax Breakdown',
                  style: appTextStyle(
                    11,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
                SizedBox(height: height * 0.008),
                // 0% Tax
                _buildTaxSlabRow(
                  '0%',
                  item.amount0,
                  item.sgst0,
                  item.cgst0,
                  width,
                ),
                // 1% Tax
                _buildTaxSlabRow(
                  '1%',
                  item.amount1,
                  item.sgst1,
                  item.cgst1,
                  width,
                ),
                // 3% Tax
                _buildTaxSlabRow(
                  '3%',
                  item.amount3,
                  item.sgst3,
                  item.cgst3,
                  width,
                ),
                // 5% Tax
                _buildTaxSlabRow(
                  '5%',
                  item.amount5,
                  item.sgst5,
                  item.cgst5,
                  width,
                ),
                // 12% Tax
                _buildTaxSlabRow(
                  '12%',
                  item.amount12,
                  item.sgst12,
                  item.cgst12,
                  width,
                ),
                // 18% Tax
                _buildTaxSlabRow(
                  '18%',
                  item.amount18,
                  item.sgst18,
                  item.cgst18,
                  width,
                ),
                // 40% Tax
                _buildTaxSlabRow(
                  '40%',
                  item.amount40,
                  item.sgst40,
                  item.cgst40,
                  width,
                ),
                SizedBox(height: height * 0.01),
                Divider(color: AppColors.borderColor, height: 1),
                SizedBox(height: height * 0.01),
                // Summary Row
                Row(
                  children: [
                    _detailItem(
                      'Cash Discount',
                      '₹${NumberFormat('#,##,##0.00').format(item.cashDiscount ?? 0)}',
                      width,
                    ),
                    _detailItem(
                      'Round Off',
                      '₹${NumberFormat('#,##,##0.00').format(item.roundOff ?? 0)}',
                      width,
                    ),
                    _detailItem(
                      'Total',
                      '₹${NumberFormat('#,##,##0.00').format(item.total ?? 0)}',
                      width,
                      valueColor: AppColors.green,
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSalesTaxSplitSummaryRow(
    dynamic item,
    int index,
    double height,
    double width,
    TaxReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;

    String formattedDate = 'N/A';
    if (item.invoiceDate != null) {
      try {
        final date = DateTime.parse(item.invoiceDate!);
        formattedDate =
            '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
      } catch (_) {
        formattedDate = item.invoiceDate ?? 'N/A';
      }
    }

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
                  ? AppColors.primaryBlueColor.withOpacity(0.05)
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
                  flex: 2,
                  child: AppText(
                    text: formattedDate,
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: (item.invoiceNo?.isEmpty ?? true)
                        ? 'N/A'
                        : item.invoiceNo!,
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: (item.invoiceType?.isEmpty ?? true)
                        ? 'N/A'
                        : item.invoiceType!,
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.mediumGrey,
                  size: 20,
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
                AppText(
                  text: 'Tax Breakdown',
                  style: appTextStyle(
                    11,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
                SizedBox(height: height * 0.01),
                // Row 1: 0 Amount | 0% GST | 5 Amount | 5% GST | 12 Amount
                Row(
                  children: [
                    _summaryCell('0 Amount', item.amount0, width),
                    _summaryCell('0% GST', item.gst0, width),
                    _summaryCell('5 Amount', item.amount5, width),
                    _summaryCell('5% GST', item.gst5, width),
                    _summaryCell('12 Amount', item.amount12, width),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: 12% GST | 18 Amount | 18% GST | 40 Amount | 40% GST
                Row(
                  children: [
                    _summaryCell('12% GST', item.gst12, width),
                    _summaryCell('18 Amount', item.amount18, width),
                    _summaryCell('18% GST', item.gst18, width),
                    _summaryCell('40 Amount', item.amount40, width),
                    _summaryCell('40% GST', item.gst40, width),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _summaryCell(String label, num? value, double width) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: label,
            style: appTextStyle(9, FontWeight.w400, AppColors.mediumGrey),
          ),
          const SizedBox(height: 2),
          AppText(
            text: NumberFormat('#,##,##0.00').format(value ?? 0),
            style: appTextStyle(
              11,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaxSlabRow(
    String slab,
    num? amount,
    num? sgst,
    num? cgst,
    double width,
  ) {
    // Skip if all values are 0 or null
    if ((amount ?? 0) == 0 && (sgst ?? 0) == 0 && (cgst ?? 0) == 0) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: width * 0.015),
      child: Row(
        children: [
          SizedBox(
            width: width * 0.1,
            child: AppText(
              text: slab,
              style: appTextStyle(
                11,
                FontWeight.w600,
                AppColors.primaryBlueColor,
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: 'Amount',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                      AppText(
                        text:
                            '₹${NumberFormat('#,##,##0.00').format(amount ?? 0)}',
                        style: appTextStyle(
                          11,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: 'SGST',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                      AppText(
                        text:
                            '₹${NumberFormat('#,##,##0.00').format(sgst ?? 0)}',
                        style: appTextStyle(
                          11,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: 'CGST',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                      AppText(
                        text:
                            '₹${NumberFormat('#,##,##0.00').format(cgst ?? 0)}',
                        style: appTextStyle(
                          11,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailItem(
    String label,
    String value,
    double width, {
    Color? valueColor,
  }) {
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

  Widget _buildGstr1Row(
    Gstr1Detail item,
    String billType,
    int index,
    double height,
    double width,
    TaxReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final isHsn = billType.startsWith('HSN');

    String formattedDate = 'N/A';
    final rawDate = item.invoiceDate;
    if (rawDate != null) {
      try {
        final date = DateTime.parse(rawDate);
        formattedDate =
            '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)}';
      } catch (_) {
        formattedDate = rawDate;
      }
    }

    final partyName = billType == 'B2B'
        ? (item.receiverName ?? 'N/A')
        : (item.customerName ?? 'N/A');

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
                  ? AppColors.primaryBlueColor.withOpacity(0.05)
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
                if (isHsn) ...[
                  Expanded(
                    flex: 2,
                    child: AppText(
                      text: item.hsn ?? 'N/A',
                      style: appTextStyle(12, FontWeight.w600, AppColors.primaryBlueColor),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: AppText(
                      text: item.description ?? 'N/A',
                      style: appTextStyle(12, FontWeight.w500, AppColors.primaryTextColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: AppText(
                      text: item.uqc ?? 'N/A',
                      style: appTextStyle(12, FontWeight.w500, AppColors.primaryTextColor),
                    ),
                  ),
                ] else ...[
                  Expanded(
                    flex: 3,
                    child: AppText(
                      text: partyName,
                      style: appTextStyle(12, FontWeight.w500, AppColors.primaryTextColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: AppText(
                      text: item.invoiceNumber ?? 'N/A',
                      style: appTextStyle(12, FontWeight.w600, AppColors.primaryBlueColor),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: AppText(
                      text: formattedDate,
                      style: appTextStyle(12, FontWeight.w500, AppColors.primaryTextColor),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: AppText(
                      text: '₹${NumberFormat('#,##,##0').format(item.invoiceValue ?? 0)}',
                      style: appTextStyle(12, FontWeight.w700, AppColors.green),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.mediumGrey,
                  size: 20,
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
            child: isHsn
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _detailItem('Total Qty', '${item.totalQuantity ?? 0}', width),
                          _detailItem('Total Value', '₹${NumberFormat('#,##,##0.00').format(item.totalValue ?? 0)}', width, valueColor: AppColors.green),
                          _detailItem('Taxable Value', '₹${NumberFormat('#,##,##0.00').format(item.taxableValue ?? 0)}', width),
                        ],
                      ),
                      SizedBox(height: height * 0.01),
                      Row(
                        children: [
                          _detailItem('GST %', '${item.gstPercent ?? 0}%', width),
                          _detailItem('IGST', '₹${NumberFormat('#,##,##0.00').format(item.integratedTax ?? 0)}', width),
                          _detailItem('CGST', '₹${NumberFormat('#,##,##0.00').format(item.centralTax ?? 0)}', width),
                        ],
                      ),
                      SizedBox(height: height * 0.01),
                      Row(
                        children: [
                          _detailItem('SGST/UTGST', '₹${NumberFormat('#,##,##0.00').format(item.stateUTTax ?? 0)}', width),
                          _detailItem('Cess', '₹${NumberFormat('#,##,##0.00').format(item.cessAmount ?? 0)}', width),
                          _detailItem('Total Tax', '₹${NumberFormat('#,##,##0.00').format(item.totalTaxAmt ?? 0)}', width, valueColor: AppColors.primaryBlueColor),
                        ],
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _detailItem('Invoice Type', item.invoiceType ?? 'N/A', width),
                          _detailItem('Place of Supply', (item.placeOfSupply?.isEmpty ?? true) ? 'N/A' : item.placeOfSupply!, width),
                          if (billType == 'B2B')
                            _detailItem('eCommerce GSTIN', (item.eCommerceGSTIN?.isEmpty ?? true) ? 'N/A' : item.eCommerceGSTIN!, width)
                          else
                            _detailItem('eCommerce GSTIN', (item.eCommerceGSTIN?.isEmpty ?? true) ? 'N/A' : item.eCommerceGSTIN!, width),
                        ],
                      ),
                      SizedBox(height: height * 0.01),
                      if (billType == 'B2B')
                        Padding(
                          padding: EdgeInsets.only(bottom: height * 0.01),
                          child: Row(
                            children: [
                              _detailItem('GSTIN', (item.gstin?.isEmpty ?? true) ? 'N/A' : item.gstin!, width),
                              _detailItem('Reverse Charge', item.reverseCharge ?? 'N', width),
                              _detailItem('Receiver Name', (item.receiverName?.isEmpty ?? true) ? 'N/A' : item.receiverName!, width),
                            ],
                          ),
                        ),
                      Row(
                        children: [
                          _detailItem('Rate', '${item.rate ?? 0}%', width),
                          _detailItem('Taxable Value', '₹${NumberFormat('#,##,##0.00').format(item.taxableValue ?? 0)}', width),
                          _detailItem('Invoice Value', '₹${NumberFormat('#,##,##0.00').format(item.invoiceValue ?? 0)}', width, valueColor: AppColors.green),
                        ],
                      ),
                      SizedBox(height: height * 0.01),
                      Row(
                        children: [
                          _detailItem('IGST', '₹${NumberFormat('#,##,##0.00').format(item.integratedTax ?? 0)}', width),
                          _detailItem('CGST', '₹${NumberFormat('#,##,##0.00').format(item.centralTax ?? 0)}', width),
                          _detailItem('SGST/UTGST', '₹${NumberFormat('#,##,##0.00').format(item.stateUTTax ?? 0)}', width),
                        ],
                      ),
                      SizedBox(height: height * 0.01),
                      Row(
                        children: [
                          _detailItem('Cess', '₹${NumberFormat('#,##,##0.00').format(item.cessAmount ?? 0)}', width),
                          _detailItem('Total Tax', '₹${NumberFormat('#,##,##0.00').format(item.totalTaxAmt ?? 0)}', width, valueColor: AppColors.primaryBlueColor),
                          const Expanded(child: SizedBox()),
                        ],
                      ),
                    ],
                  ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(
    double height,
    double width,
    TaxReportController controller,
  ) {
    final bool hasReportSelected = controller.selectedReportType != null;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasReportSelected
                ? Icons.receipt_long_outlined
                : Icons.assignment_outlined,
            size: width * 0.15,
            color: AppColors.mediumGrey.withOpacity(0.4),
          ),
          SizedBox(height: height * 0.015),
          AppText(
            text: hasReportSelected ? 'No data found' : 'Select a Report Type',
            style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
          ),
          SizedBox(height: height * 0.005),
          AppText(
            text: hasReportSelected
                ? 'Try adjusting your filters'
                : 'Choose a report from the dropdown above to get started',
            style: appTextStyle(
              12,
              FontWeight.w400,
              AppColors.mediumGrey.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _formatDateShort(DateTime? date) {
    if (date == null) return 'N/A';
    return DateFormat('dd MMM yy').format(date);
  }
}
