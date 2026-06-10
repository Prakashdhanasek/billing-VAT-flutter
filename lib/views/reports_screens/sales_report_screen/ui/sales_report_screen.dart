import 'package:accounting_flutter/model/response_model/master_reponse_model/get_area_wise_sales_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/sales_item_summary_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/sales_return_detail_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_area_wise_summary_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_category_sales_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_daybook_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_sales_by_items_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_sales_invoise_wise_profit.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_sales_profit_analysis_repost_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/views/reports_screens/sales_report_screen/widgets/sales_filter_dialog.dart';
import 'package:accounting_flutter/views/reports_screens/sales_report_screen/controller/sales_report_controller.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key});

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  bool _isKotModule = false;

  @override
  void initState() {
    super.initState();
    _loadUserModule();
    // Reset all data when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SalesReportController>().resetAll();
    });
  }

  Future<void> _loadUserModule() async {
    final moduleName = await SecureStorage.getUserModuleName();
    if (mounted) {
      setState(() {
        _isKotModule = moduleName == 'kitchen_order_ticket';
      });
    }
  }

  Future<void> _showFilterDialog({bool isInitial = false}) async {
    final controller = context.read<SalesReportController>();
    // Show item filter only for Sales Profit Analysis
    final showItemFilter =
        controller.selectedReportType == 'Sales Profit Analysis';
    final showAreaFilter =
        controller.selectedReportType == 'Area Wise Detail Report' ||
        controller.selectedReportType == 'Area Wise Summary Report';
    final showSaleTypeFilter = controller.selectedReportType == 'Day Book' ||
        controller.selectedReportType == 'Invoice Wise Profit' ||
        controller.selectedReportType == 'Sales Profit Analysis' ||
        controller.selectedReportType == 'Area Wise Detail Report' ||
        controller.selectedReportType == 'Area Wise Summary Report' ||
      controller.selectedReportType == 'Sales Item Summary' ||
      controller.selectedReportType == 'Sales Return Detail';
    final showPartyFilter =
      controller.selectedReportType != 'Sales Item Summary' &&
      controller.selectedReportType != 'Sales Return Detail';

    final bool isTablet = MediaQuery.of(context).size.width >= 600;
    final Map<String, dynamic>? result;
    if (isTablet) {
      result = await showDialog<Map<String, dynamic>>(
        context: context,
        barrierColor: Colors.black.withOpacity(0.4),
        barrierDismissible: !isInitial,
        builder: (context) => SalesFilterDialog(
          isInitial: isInitial,
          initialFromDate: controller.fromDate,
          initialToDate: controller.toDate,
          initialPartyName: controller.selectedPartyName,
          initialCustomerId: controller.selectedCustomerId,
          initialBranchId: controller.selectedBranchId,
          initialItemName: controller.selectedItemName,
          initialItemId: controller.selectedItemId,
          showItemFilter: showItemFilter,
          showAreaFilter: showAreaFilter,
          initialAreaName: controller.selectedAreaName,
          showSaleTypeFilter: showSaleTypeFilter,
          initialSaleType: controller.selectedSaleType,
          showPartyFilter: showPartyFilter,
        ),
      );
    } else {
      result = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        isDismissible: !isInitial,
        enableDrag: !isInitial,
        backgroundColor: Colors.transparent,
        builder: (context) => SalesFilterDialog(
          isInitial: isInitial,
          initialFromDate: controller.fromDate,
          initialToDate: controller.toDate,
          initialPartyName: controller.selectedPartyName,
          initialCustomerId: controller.selectedCustomerId,
          initialBranchId: controller.selectedBranchId,
          initialItemName: controller.selectedItemName,
          initialItemId: controller.selectedItemId,
          showItemFilter: showItemFilter,
          showAreaFilter: showAreaFilter,
          initialAreaName: controller.selectedAreaName,
          showSaleTypeFilter: showSaleTypeFilter,
          initialSaleType: controller.selectedSaleType,
          showPartyFilter: showPartyFilter,
        ),
      );
    }

    if (result != null) {
      if (result['reset'] == true) {
        controller.clearFilters();
        controller.clearData();
        return;
      }
      controller.setFilterDates(
        fromDate: result['fromDate'],
        toDate: result['toDate'],
      );
      controller.setSelectedParty(
        name: result['partyName'],
        customerId: result['customerId'],
      );
      controller.setSelectedBranch(branchId: result['branchId']);
      controller.setSelectedItem(
        name: result['itemName'],
        itemId: result['itemId'],
      );
      controller.setSelectedArea(areaName: result['areaName']);
      controller.setSelectedSaleType((result['saleType'] as String?) ?? 'all');
      controller.fetchReportData(
        context: context,
        fromDate: result['fromDate'],
        toDate: result['toDate'],
        customerId: result['customerId'],
        branchId: result['branchId'],
        itemId: result['itemId'],
        area: result['areaName'],
        saleType: result['saleType'],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    final bool isTablet = width >= 600;
    final bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Sales Report',
        showBackButton: true,
        actions: [
          Consumer<SalesReportController>(
            builder: (context, controller, child) {
              // Only show icons after report type is selected and has data
              if (controller.selectedReportType == null) {
                return const SizedBox.shrink();
              }

              // Check if there is data to export
              final hasData =
                  (controller.selectedReportType == 'Day Book' &&
                      controller.transactions.isNotEmpty) ||
                  (controller.selectedReportType == 'Sales item wise profit' &&
                      controller.salesByItemList.isNotEmpty) ||
                  (controller.selectedReportType == 'Sales by Category' &&
                      controller.categorySalesList.isNotEmpty) ||
                  (controller.selectedReportType == 'Invoice Wise Profit' &&
                      controller.invoiceWiseProfitList.isNotEmpty) ||
                  (controller.selectedReportType == 'Sales Profit Analysis' &&
                      controller.salesProfitAnalysisList.isNotEmpty) ||
                  (controller.selectedReportType == 'Area Wise Detail Report' &&
                      controller.areaWiseList.isNotEmpty) ||
                  (controller.selectedReportType == 'Area Wise Summary Report' &&
                      controller.areaWiseSummaryList.isNotEmpty) ||
                  (controller.selectedReportType == 'Sales Item Summary' &&
                      controller.salesItemSummaryList.isNotEmpty) ||
                    (controller.selectedReportType == 'Sales Return Detail' &&
                      controller.salesReturnDetailRows.isNotEmpty);

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Download/Export button
                  if (hasData)
                    GestureDetector(
                      onTap: () => controller.exportToExcel(context: context),
                      child: Container(
                        padding: EdgeInsets.all(
                          isTablet ? width * 0.015 : width * 0.02,
                        ),
                        margin: EdgeInsets.only(
                          right: isTablet ? width * 0.015 : width * 0.02,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border:
                              Border.all(color: AppColors.green, width: 1),
                        ),
                        child: Icon(
                          Icons.download_rounded,
                          size: isTablet ? height * 0.028 : height * 0.023,
                          color: AppColors.green,
                        ),
                      ),
                    ),
                  // Filter button
                  GestureDetector(
                    onTap: _showFilterDialog,
                    child: Container(
                      padding: EdgeInsets.all(
                        isTablet ? width * 0.015 : width * 0.02,
                      ),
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
                        height: isTablet ? height * 0.028 : height * 0.023,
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
      body: Consumer<SalesReportController>(
        builder: (context, controller, child) {
          return Column(
            children: [
              // Report Type Dropdown
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? width * 0.04 : width * 0.04,
                  vertical: isTablet ? height * 0.018 : height * 0.015,
                ),
                child: Container(
                  height: isTablet ? height * 0.065 : height * 0.06,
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
                    hint: Text(
                      'Select Report Type',
                      style: appTextStyle(
                        isTablet ? 15.0 : 14.0,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    dropdownColor: AppColors.whiteColor,
                    iconEnabledColor: AppColors.primaryTextColor,
                    style: appTextStyle(
                      isTablet ? 15.0 : 14.0,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    items: controller.reportTypes
                        .where((value) => !_isKotModule || 
                            (value != 'Area Wise Detail Report' && value != 'Area Wise Summary Report'))
                        .map((String value) {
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
                _buildSummaryHeader(height, width, controller, isTablet),

                // Filter indicator
                if (controller.hasActiveFilters)
                  _buildFilterIndicator(height, width, controller, isTablet),

                // Table Header (different for each report type)
                if (controller.selectedReportType == 'Sales item wise profit')
                  _buildSalesByItemTableHeader(width)
                else if (controller.selectedReportType == 'Sales by Category')
                  _buildSalesByCategoryTableHeader(width)
                else if (controller.selectedReportType == 'Invoice Wise Profit')
                  _buildInvoiceWiseProfitTableHeader(width)
                else if (controller.selectedReportType ==
                    'Sales Profit Analysis')
                  _buildSalesProfitAnalysisTableHeader(width)
                else if (controller.selectedReportType == 'Area Wise Detail Report')
                  _buildAreaWiseTableHeader(width)
                else if (controller.selectedReportType == 'Area Wise Summary Report')
                  _buildAreaWiseSummaryTableHeader(width)
                else if (controller.selectedReportType == 'Sales Item Summary')
                  _buildSalesItemSummaryTableHeader(width)
                else if (controller.selectedReportType == 'Sales Return Detail')
                  _buildSalesReturnDetailTableHeader(width)
                else
                  _buildTableHeader(width),
              ],

              // Content List (different for each report type)
              Expanded(
                child: controller.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildReportContent(height, width, controller, isTablet),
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
    SalesReportController controller,
    bool isTablet,
  ) {
    final isSalesByItem =
        controller.selectedReportType == 'Sales item wise profit';
    final isSalesByCategory =
        controller.selectedReportType == 'Sales by Category';
    final isInvoiceWiseProfit =
        controller.selectedReportType == 'Invoice Wise Profit';
    final isSalesProfitAnalysis =
        controller.selectedReportType == 'Sales Profit Analysis';
    final isAreaWise =
        controller.selectedReportType == 'Area Wise Detail Report';
    final isAreaWiseSummary =
        controller.selectedReportType == 'Area Wise Summary Report';
    final isItemSummary =
        controller.selectedReportType == 'Sales Item Summary';
    final isSalesReturnDetail =
      controller.selectedReportType == 'Sales Return Detail';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.04,
        vertical: height * 0.015,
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
                  height: isTablet ? height * 0.06 : height * 0.05,
                  width: isTablet ? width * 0.07 : width * 0.11,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Image.asset(
                      isSalesByItem ||
                              isSalesByCategory ||
                              isSalesProfitAnalysis ||
                              isAreaWise ||
                              isAreaWiseSummary ||
                                isItemSummary ||
                                isSalesReturnDetail
                          ? AppAssets.items
                          : AppAssets.sales,
                      height: isTablet ? width * 0.035 : width * 0.05,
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
                          isTablet ? 18.0 : 16.0,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text: isSalesByItem
                            ? '${controller.totalItemsCount} Item(s)'
                            : isSalesByCategory
                            ? '${controller.totalCategoriesCount} Category(s)'
                            : isInvoiceWiseProfit
                            ? '${controller.totalInvoicesCount} Invoice(s)'
                            : isSalesProfitAnalysis
                            ? '${controller.totalAnalysisDetailsCount} Detail(s)'
                            : isAreaWise
                            ? '${controller.areaWiseAreasCount} Area(s)'
                            : isAreaWiseSummary
                            ? '${controller.areaWiseSummaryAreasCount} Area(s)'
                            : isItemSummary
                            ? '${controller.salesItemSummaryCount} Item(s)'
                            : isSalesReturnDetail
                            ? '${controller.salesReturnDetailCount} Row(s)'
                            : '${controller.totalTransactionsCount} Transaction(s)',
                        style: appTextStyle(
                          isTablet ? 13.0 : 12.0,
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
          if (isSalesByItem)
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.025,
                    vertical: height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    border: Border.all(
                      color: AppColors.primaryBlueColor,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Sale Value',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text: '₹${_formatAmount(controller.totalSaleValue)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.primaryBlueColor,
                        ),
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
                    color: AppColors.green.withOpacity(0.1),
                    border: Border.all(color: AppColors.green, width: 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Profit',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text: '₹${_formatAmount(controller.totalProfit)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else if (isSalesByCategory)
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.025,
                    vertical: height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    border: Border.all(
                      color: AppColors.primaryBlueColor,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Sale Value',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text:
                            '₹${_formatAmount(controller.totalCategorySaleValue)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.primaryBlueColor,
                        ),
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
                    color: AppColors.green.withOpacity(0.1),
                    border: Border.all(color: AppColors.green, width: 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Profit',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text:
                            '₹${_formatAmount(controller.totalCategoryProfit)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else if (isInvoiceWiseProfit)
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.025,
                    vertical: height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    border: Border.all(
                      color: AppColors.primaryBlueColor,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Bill Amount',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text:
                            '₹${_formatAmount(controller.totalInvoiceBillAmount)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.primaryBlueColor,
                        ),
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
                    color: AppColors.green.withOpacity(0.1),
                    border: Border.all(color: AppColors.green, width: 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Profit',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text:
                            '₹${_formatAmount(controller.totalInvoiceBillProfit)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else if (isSalesProfitAnalysis)
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.025,
                    vertical: height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    border: Border.all(
                      color: AppColors.primaryBlueColor,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Net Amount',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text:
                            '₹${_formatAmount(controller.totalAnalysisNetAmount)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.primaryBlueColor,
                        ),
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
                    color: AppColors.green.withOpacity(0.1),
                    border: Border.all(color: AppColors.green, width: 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Profit',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text:
                            '₹${_formatAmount(controller.totalAnalysisProfit)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else if (isAreaWise)
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.025,
                    vertical: height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    border: Border.all(
                      color: AppColors.primaryBlueColor,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Total Qty',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text:
                            '${_formatAmount(controller.areaWiseGrandTotalQty)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.primaryBlueColor,
                        ),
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
                    color: AppColors.green.withOpacity(0.1),
                    border: Border.all(color: AppColors.green, width: 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Total Amt',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text:
                            '₹${_formatAmount(controller.areaWiseGrandTotalAmount)}',
                        style: appTextStyle(
                          13,
                          FontWeight.w700,
                          AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else if (isAreaWiseSummary)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.025,
                vertical: height * 0.008,
              ),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.1),
                border: Border.all(
                  color: AppColors.primaryBlueColor,
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppText(
                    text: 'Total Qty',
                    style: appTextStyle(
                      10,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                  SizedBox(height: height * 0.003),
                  AppText(
                    text:
                        '${_formatAmount(controller.areaWiseSummaryGrandTotalQty)}',
                    style: appTextStyle(
                      13,
                      FontWeight.w700,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ],
              ),
            )
          else if (isItemSummary)
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.025,
                    vertical: height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    border: Border.all(color: AppColors.primaryBlueColor, width: 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Total Qty',
                        style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text: '${_formatAmount(controller.salesItemSummaryTotalQty)}',
                        style: appTextStyle(13, FontWeight.w700, AppColors.primaryBlueColor),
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
                    color: AppColors.green.withOpacity(0.1),
                    border: Border.all(color: AppColors.green, width: 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Total Amount',
                        style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text: '₹${_formatAmount(controller.salesItemSummaryTotalAmount)}',
                        style: appTextStyle(13, FontWeight.w700, AppColors.green),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else if (isSalesReturnDetail)
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.025,
                    vertical: height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    border: Border.all(color: AppColors.primaryBlueColor, width: 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Total Qty',
                        style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text: '${_formatAmount(controller.salesReturnDetailTotalQty)}',
                        style: appTextStyle(13, FontWeight.w700, AppColors.primaryBlueColor),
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
                    color: AppColors.green.withOpacity(0.1),
                    border: Border.all(color: AppColors.green, width: 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Total Amount',
                        style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text: '₹${_formatAmount(controller.salesReturnDetailTotalAmount)}',
                        style: appTextStyle(13, FontWeight.w700, AppColors.green),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.03,
                vertical: height * 0.008,
              ),
              decoration: BoxDecoration(
                color: AppColors.green.withOpacity(0.1),
                border: Border.all(color: AppColors.green, width: 1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppText(
                    text: 'Total Bill',
                    style: appTextStyle(
                      10,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                  SizedBox(height: height * 0.003),
                  AppText(
                    text: '₹${_formatAmount(controller.totalBillAmount)}',
                    style: appTextStyle(14, FontWeight.w700, AppColors.green),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterIndicator(
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.04,
        vertical: height * 0.01,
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
              controller.clearFilters();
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
            text: controller.selectedReportType == 'Sales item wise profit'
                ? '${controller.salesByItemList.length} results'
                : controller.selectedReportType == 'Sales by Category'
                ? '${controller.categorySalesList.length} results'
                : controller.selectedReportType == 'Invoice Wise Profit'
                ? '${controller.invoiceWiseProfitList.length} results'
                : controller.selectedReportType == 'Sales Profit Analysis'
                ? '${controller.salesProfitAnalysisList.length} results'
                : controller.selectedReportType == 'Area Wise Detail Report'
                ? '${controller.areaWiseList.length} results'
                : controller.selectedReportType == 'Area Wise Summary Report'
                ? '${controller.areaWiseSummaryList.length} results'
                : controller.selectedReportType == 'Sales Item Summary'
                ? '${controller.salesItemSummaryList.length} results'
                : controller.selectedReportType == 'Sales Return Detail'
                ? '${controller.salesReturnDetailRows.length} results'
                : '${controller.transactions.length} results',
            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.03,
        vertical: width * 0.025,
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
          _headerCell(
            'Bill Amt',
            flex: 2,
            width: width,
            align: TextAlign.right,
          ),
        ],
      ),
    );
  }

  Widget _buildSalesByItemTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.03,
        vertical: width * 0.025,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          _headerCell('Item', flex: 4, width: width),
          _headerCell('Qty', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Sale', flex: 2, width: width, align: TextAlign.right),
          _headerCell('Profit', flex: 2, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  Widget _buildSalesByCategoryTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.03,
        vertical: width * 0.025,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          _headerCell('Category', flex: 4, width: width),
          _headerCell('Qty', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Sale', flex: 2, width: width, align: TextAlign.right),
          _headerCell('Profit', flex: 2, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  Widget _buildInvoiceWiseProfitTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.03,
        vertical: width * 0.025,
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
          _headerCell('Customer', flex: 3, width: width),
          _headerCell(
            'Bill Amt',
            flex: 2,
            width: width,
            align: TextAlign.right,
          ),
          _headerCell('Profit', flex: 2, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  Widget _buildSalesProfitAnalysisTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.03,
        vertical: width * 0.025,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          _headerCell('Invoice', flex: 2, width: width),
          _headerCell('Item', flex: 3, width: width),
          _headerCell('Qty', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Net Amt', flex: 2, width: width, align: TextAlign.right),
          _headerCell('Profit', flex: 2, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  // Build content based on report type
  Widget _buildReportContent(
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    switch (controller.selectedReportType) {
      case 'Sales item wise profit':
        return controller.salesByItemList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.salesByItemList.length,
                itemBuilder: (context, index) {
                  return _buildSalesByItemRow(
                    controller.salesByItemList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                  );
                },
              );
      case 'Sales by Category':
        return controller.categorySalesList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.categorySalesList.length,
                itemBuilder: (context, index) {
                  return _buildSalesByCategoryRow(
                    controller.categorySalesList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                  );
                },
              );
      case 'Invoice Wise Profit':
        return controller.invoiceWiseProfitList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.invoiceWiseProfitList.length,
                itemBuilder: (context, index) {
                  return _buildInvoiceWiseProfitRow(
                    controller.invoiceWiseProfitList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                  );
                },
              );
      case 'Sales Profit Analysis':
        return controller.salesProfitAnalysisList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.salesProfitAnalysisList.length,
                itemBuilder: (context, index) {
                  return _buildSalesProfitAnalysisRow(
                    controller.salesProfitAnalysisList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                  );
                },
              );
      case 'Area Wise Detail Report':
        return controller.areaWiseList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.areaWiseList.length,
                itemBuilder: (context, index) {
                  return _buildAreaWiseRow(
                    controller.areaWiseList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                  );
                },
              );
      case 'Area Wise Summary Report':
        return controller.areaWiseSummaryList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.areaWiseSummaryList.length,
                itemBuilder: (context, index) {
                  return _buildAreaWiseSummaryRow(
                    controller.areaWiseSummaryList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                  );
                },
              );
      case 'Sales Item Summary':
        return controller.salesItemSummaryList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.salesItemSummaryList.length,
                itemBuilder: (context, index) {
                  return _buildSalesItemSummaryRow(
                    controller.salesItemSummaryList[index],
                    index,
                    height,
                    width,
                    isTablet,
                  );
                },
              );
      case 'Sales Return Detail':
        return controller.salesReturnDetailRows.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.salesReturnDetailRows.length,
                itemBuilder: (context, index) {
                  return _buildSalesReturnDetailRow(
                    controller.salesReturnDetailRows[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                  );
                },
              );
      case 'Day Book':
      default:
        return controller.transactions.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.transactions.length,
                itemBuilder: (context, index) {
                  return _buildTableRow(
                    controller.transactions[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                  );
                },
              );
    }
  }

  Widget _buildSalesItemSummaryTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: width * 0.04, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.08),
        border: Border(bottom: BorderSide(color: AppColors.borderColor)),
      ),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text('Item Name', style: appTextStyle(11, FontWeight.w700, AppColors.primaryTextColor))),
          Expanded(flex: 2, child: Text('Category', style: appTextStyle(11, FontWeight.w700, AppColors.primaryTextColor))),
          Expanded(flex: 1, child: Text('Qty', textAlign: TextAlign.right, style: appTextStyle(11, FontWeight.w700, AppColors.primaryTextColor))),
          Expanded(flex: 2, child: Text('Amount', textAlign: TextAlign.right, style: appTextStyle(11, FontWeight.w700, AppColors.primaryTextColor))),
        ],
      ),
    );
  }

  Widget _buildSalesItemSummaryRow(
    SalesItemSummaryRow row,
    int index,
    double height,
    double width,
    bool isTablet,
  ) {
    final isEven = index % 2 == 0;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: width * 0.04, vertical: height * 0.012),
      color: isEven ? Colors.white : AppColors.lightGrey.withOpacity(0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.itemName ?? '-',
                      style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                    if (row.variantName != null && row.variantName!.isNotEmpty)
                      Text(
                        row.variantName!,
                        style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                      ),
                    if (row.itemCode != null && row.itemCode!.isNotEmpty)
                      Text(
                        row.itemCode!,
                        style: appTextStyle(10, FontWeight.w400, AppColors.mediumGrey),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.category ?? '-',
                      style: appTextStyle(12, FontWeight.w500, AppColors.primaryTextColor),
                    ),
                    if (row.manufacturer != null && row.manufacturer!.isNotEmpty)
                      Text(
                        row.manufacturer!,
                        style: appTextStyle(10, FontWeight.w400, AppColors.mediumGrey),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 1,
                child: Text(
                  _formatAmount(row.quantity ?? 0),
                  textAlign: TextAlign.right,
                  style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '₹${_formatAmount(row.totalAmount ?? 0)}',
                  textAlign: TextAlign.right,
                  style: appTextStyle(13, FontWeight.w700, AppColors.primaryBlueColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSalesReturnDetailTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: width * 0.03, vertical: width * 0.025),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          _headerCell('Invoice No', flex: 2, width: width),
          _headerCell('MOP', flex: 2, width: width),
          _headerCell('Customer', flex: 3, width: width),
          _headerCell('Product', flex: 3, width: width),
        ],
      ),
    );
  }

  Widget _buildSalesReturnDetailRow(
    SalesReturnDetailRow row,
    int index,
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    final isExpanded = controller.expandedIndex == index;

    final productName =
        row.variantName != null && row.variantName!.isNotEmpty
            ? '${row.productName ?? '-'} (${row.variantName})'
            : (row.productName ?? '-');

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
                  flex: 2,
                  child: AppText(
                    text: row.invoiceNo ?? '-',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: row.mop ?? '-',
                    style: appTextStyle(
                      isTablet ? 12.0 : 10.0,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: (row.customer ?? '').isEmpty ? '-' : (row.customer ?? '-'),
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
                    text: productName,
                    style: appTextStyle(
                      isTablet ? 12.0 : 10.0,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                    _detailItem('Date', _formatDateTime(row.invoiceDate), width),
                    _detailItem('Invoice Type', row.invoiceType ?? '-', width),
                    _detailItem('Tax Type', row.taxType ?? '-', width),
                  ],
                ),
                SizedBox(height: height * 0.012),
                Row(
                  children: [
                    _detailItem('Contact', (row.contactNo ?? '').isEmpty ? '-' : (row.contactNo ?? '-'), width),
                    _detailItem('Address', (row.address ?? '').isEmpty ? '-' : (row.address ?? '-'), width),
                    _detailItem('Unit', (row.unit ?? '').isEmpty ? '-' : (row.unit ?? '-'), width),
                  ],
                ),
                SizedBox(height: height * 0.012),
                Row(
                  children: [
                    _detailItem('Qty', _formatAmount(row.quantity), width, valueColor: AppColors.primaryBlueColor),
                    _detailItem('Price', '₹${_formatAmount(row.price)}', width),
                    _detailItem('Amount', '₹${_formatAmount(row.amount)}', width, valueColor: AppColors.green),
                  ],
                ),
                SizedBox(height: height * 0.012),
                Row(
                  children: [
                    _detailItem('Gross', '₹${_formatAmount(row.grossAmount)}', width),
                    _detailItem('Taxable', '₹${_formatAmount(row.taxableAmount)}', width),
                    _detailItem('Bill', '₹${_formatAmount(row.billAmount)}', width, valueColor: AppColors.primaryBlueColor),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Sales by Item row
  Widget _buildSalesByItemRow(
    SalesByItemData item,
    int index,
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final profitMargin = item.profitMargin ?? 0;
    final isPositiveProfit = (item.profit ?? 0) >= 0;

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
                // Item Name & Code
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.variantName != null && item.variantName!.isNotEmpty
                            ? '${item.itemName ?? '-'} (${item.variantName})'
                            : item.itemName ?? '-',
                        style: appTextStyle(
                          isTablet ? 13.0 : 11.0,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: item.itemCode ?? '-',
                        style: appTextStyle(
                          isTablet ? 11.0 : 9.0,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Quantity
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${item.quantity ?? 0}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Sale Value
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '₹${_formatAmount(item.saleValue)}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                // Profit
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '₹${_formatAmount(item.profit)}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w700,
                      isPositiveProfit ? AppColors.green : Colors.red,
                    ),
                    textAlign: TextAlign.right,
                  ),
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
                // Row 1: Item Details
                Row(
                  children: [
                    _detailItem('Item Code', item.itemCode ?? '-', width),
                    _detailItem(
                      'Item Name',
                      item.variantName != null && item.variantName!.isNotEmpty
                          ? '${item.itemName ?? '-'} (${item.variantName})'
                          : item.itemName ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Quantity',
                      '${item.quantity ?? 0}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: Values
                Row(
                  children: [
                    _detailItem(
                      'Cost Value',
                      '₹${_formatAmount(item.costValue)}',
                      width,
                    ),
                    _detailItem(
                      'Sale Value',
                      '₹${_formatAmount(item.saleValue)}',
                      width,
                    ),
                    _detailItem(
                      'Profit',
                      '₹${_formatAmount(item.profit)}',
                      width,
                      valueColor: isPositiveProfit
                          ? AppColors.green
                          : Colors.red,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 3: Profit Margin (highlighted)
                Container(
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.01,
                    horizontal: width * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: isPositiveProfit
                        ? AppColors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isPositiveProfit
                          ? AppColors.green.withOpacity(0.3)
                          : Colors.red.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Profit Margin',
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: '${profitMargin.toStringAsFixed(2)}%',
                        style: appTextStyle(
                          14,
                          FontWeight.w700,
                          isPositiveProfit ? AppColors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Sales by Category row
  Widget _buildSalesByCategoryRow(
    CategorySalesData category,
    int index,
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final profitMargin = category.profitMargin ?? 0;
    final isPositiveProfit = (category.profit ?? 0) >= 0;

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
                // Category Name & Code
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: category.subCategory ?? '-',
                        style: appTextStyle(
                          isTablet ? 13.0 : 11.0,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: category.categoryCode ?? '-',
                        style: appTextStyle(
                          isTablet ? 11.0 : 9.0,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Quantity
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${category.quantity ?? 0}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Sale Value
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '₹${_formatAmount(category.saleValue)}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                // Profit
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '₹${_formatAmount(category.profit)}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w700,
                      isPositiveProfit ? AppColors.green : Colors.red,
                    ),
                    textAlign: TextAlign.right,
                  ),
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
                // Row 1: Category Details
                Row(
                  children: [
                    _detailItem(
                      'Category Code',
                      category.categoryCode ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Category Name',
                      category.subCategory ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Quantity',
                      '${category.quantity ?? 0}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: Values
                Row(
                  children: [
                    _detailItem(
                      'Cost Value',
                      '₹${_formatAmount(category.costValue)}',
                      width,
                    ),
                    _detailItem(
                      'Sale Value',
                      '₹${_formatAmount(category.saleValue)}',
                      width,
                    ),
                    _detailItem(
                      'Profit',
                      '₹${_formatAmount(category.profit)}',
                      width,
                      valueColor: isPositiveProfit
                          ? AppColors.green
                          : Colors.red,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 3: Profit Margin (highlighted)
                Container(
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.01,
                    horizontal: width * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: isPositiveProfit
                        ? AppColors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isPositiveProfit
                          ? AppColors.green.withOpacity(0.3)
                          : Colors.red.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Profit Margin',
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: '${profitMargin.toStringAsFixed(2)}%',
                        style: appTextStyle(
                          14,
                          FontWeight.w700,
                          isPositiveProfit ? AppColors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Invoice Wise Profit row
  Widget _buildInvoiceWiseProfitRow(
    InvoiceWiseProfitData invoice,
    int index,
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final isPositiveProfit = (invoice.billProfit ?? 0) >= 0;

    // Format date
    String formattedDate = '-';
    if (invoice.invoiceDate != null) {
      try {
        final date = DateTime.parse(invoice.invoiceDate!);
        formattedDate =
            '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
      } catch (_) {
        formattedDate = invoice.invoiceDate ?? '-';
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
                // Date
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: formattedDate,
                    style: appTextStyle(
                      isTablet ? 12.0 : 10.0,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                ),
                // Invoice No
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: invoice.invoiceNo ?? '-',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                // Customer
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: invoice.customer ?? '-',
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Bill Amount
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '₹${_formatAmount(invoice.billAmount)}',
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                // Profit
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '₹${_formatAmount(invoice.billProfit)}',
                    style: appTextStyle(
                      11,
                      FontWeight.w700,
                      isPositiveProfit ? AppColors.green : Colors.red,
                    ),
                    textAlign: TextAlign.right,
                  ),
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
                // Row 1: Invoice Details
                Row(
                  children: [
                    _detailItem('Invoice No', invoice.invoiceNo ?? '-', width),
                    _detailItem(
                      'Invoice Type',
                      invoice.invoiceType ?? '-',
                      width,
                    ),
                    _detailItem('Customer', invoice.customer ?? '-', width),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: Amount Details
                Row(
                  children: [
                    _detailItem(
                      'Gross Amount',
                      '₹${_formatAmount(invoice.grossAmount)}',
                      width,
                    ),
                    _detailItem(
                      'Discount',
                      '₹${_formatAmount(invoice.discount)}',
                      width,
                      valueColor: Colors.orange,
                    ),
                    _detailItem(
                      'Taxable Amount',
                      '₹${_formatAmount(invoice.taxableAmount)}',
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 3: Tax & Bill Amount
                Row(
                  children: [
                    _detailItem(
                      'Tax Amount',
                      '₹${_formatAmount(invoice.taxAmount)}',
                      width,
                    ),
                    _detailItem(
                      'Bill Amount',
                      '₹${_formatAmount(invoice.billAmount)}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                    _detailItem(
                      'Cost Value',
                      '₹${_formatAmount(invoice.costValue)}',
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 4: Profit Details (highlighted)
                Container(
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.01,
                    horizontal: width * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: isPositiveProfit
                        ? AppColors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isPositiveProfit
                          ? AppColors.green.withOpacity(0.3)
                          : Colors.red.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: 'Sale Value',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: '₹${_formatAmount(invoice.saleValue)}',
                            style: appTextStyle(
                              12,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AppText(
                            text: 'Bill Profit',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: '₹${_formatAmount(invoice.billProfit)}',
                            style: appTextStyle(
                              14,
                              FontWeight.w700,
                              isPositiveProfit ? AppColors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Sales Profit Analysis row
  Widget _buildSalesProfitAnalysisRow(
    SalesProfitAnalysisData detail,
    int index,
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final isPositiveProfit = (detail.profit ?? 0) >= 0;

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
                // Invoice No
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: detail.invoiceNo ?? '-',
                        style: appTextStyle(
                          10,
                          FontWeight.w600,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                      AppText(
                        text: detail.invoiceType ?? '-',
                        style: appTextStyle(
                          8,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Item Name
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: (detail.variantName != null && detail.variantName!.isNotEmpty)
                            ? '${detail.itemName ?? '-'} (${detail.variantName})'
                            : detail.itemName ?? '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: detail.itemCode ?? '-',
                        style: appTextStyle(
                          8,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Quantity
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${detail.quantity ?? 0}',
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Net Amount
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '₹${_formatAmount(detail.netAmount)}',
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                // Profit
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '₹${_formatAmount(detail.profit)}',
                    style: appTextStyle(
                      11,
                      FontWeight.w700,
                      isPositiveProfit ? AppColors.green : Colors.red,
                    ),
                    textAlign: TextAlign.right,
                  ),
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
                // Row 1: Invoice Details
                Row(
                  children: [
                    _detailItem('Invoice No', detail.invoiceNo ?? '-', width),
                    _detailItem(
                      'Invoice Type',
                      detail.invoiceType ?? '-',
                      width,
                    ),
                    _detailItem('Item Code', detail.itemCode ?? '-', width),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: Item & Quantity
                Row(
                  children: [
                    _detailItem(
                      'Item Name',
                      (detail.variantName != null && detail.variantName!.isNotEmpty)
                          ? '${detail.itemName ?? '-'} (${detail.variantName})'
                          : detail.itemName ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Quantity',
                      '${detail.quantity ?? 0}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                    _detailItem(
                      'Price',
                      '₹${_formatAmount(detail.price)}',
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 3: Tax Details
                Row(
                  children: [
                    _detailItem(
                      'Taxable',
                      '₹${_formatAmount(detail.taxable)}',
                      width,
                    ),
                    _detailItem(
                      'Tax Amount',
                      '₹${_formatAmount(detail.taxAmount)}',
                      width,
                    ),
                    _detailItem(
                      'Net Amount',
                      '₹${_formatAmount(detail.netAmount)}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 4: Profit Details (highlighted)
                Container(
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.01,
                    horizontal: width * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: isPositiveProfit
                        ? AppColors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isPositiveProfit
                          ? AppColors.green.withOpacity(0.3)
                          : Colors.red.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: 'Cost Value',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: '₹${_formatAmount(detail.costValue)}',
                            style: appTextStyle(
                              12,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          AppText(
                            text: 'Sale Value',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: '₹${_formatAmount(detail.saleValue)}',
                            style: appTextStyle(
                              12,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AppText(
                            text: 'Profit',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: '₹${_formatAmount(detail.profit)}',
                            style: appTextStyle(
                              14,
                              FontWeight.w700,
                              isPositiveProfit ? AppColors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _headerCell(
    String text, {
    required int flex,
    required double width,
    TextAlign align = TextAlign.left,
  }) {
    final bool isTablet = width >= 600;
    return Expanded(
      flex: flex,
      child: AppText(
        text: text,
        style: appTextStyle(
          isTablet ? 13.0 : 11.0,
          FontWeight.w600,
          AppColors.mediumGrey,
        ),
        textAlign: align,
      ),
    );
  }

  Widget _buildTableRow(
    DaybookTransaction transaction,
    int index,
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    final isExpanded = controller.expandedIndex == index;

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
                // Date
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: _formatDateShort(
                      DateTime.tryParse(transaction.invoiceDate ?? ''),
                    ),
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                // Invoice
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: transaction.invoiceNo ?? '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryBlueColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: transaction.invoiceType ?? '-',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Party
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: transaction.party ?? '-',
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Bill Amount
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: _formatAmount(transaction.billAmount),
                    style: appTextStyle(11, FontWeight.w700, AppColors.green),
                    textAlign: TextAlign.right,
                  ),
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
                // Row 1: Invoice Details
                Row(
                  children: [
                    _detailItem(
                      'Invoice Date',
                      _formatDateShort(
                        DateTime.tryParse(transaction.invoiceDate ?? ''),
                      ),
                      width,
                    ),
                    _detailItem(
                      'Invoice Type',
                      transaction.invoiceType ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Invoice No.',
                      transaction.invoiceNo ?? '-',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: Party Details
                Row(
                  children: [
                    _detailItem('MOP', transaction.mop ?? '-', width),
                    _detailItem('Party', transaction.party ?? '-', width),
                    _detailItem('GSTIN', transaction.gstin ?? '-', width),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 3: Tax & Contact
                Row(
                  children: [
                    _detailItem('Tax Type', transaction.taxType ?? '-', width),
                    _detailItem(
                      'Contact No.',
                      transaction.contactNo ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Gross Amount',
                      '₹${_formatAmount(transaction.grossAmount)}',
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 4: Amounts
                Row(
                  children: [
                    _detailItem(
                      'Discount',
                      '₹${_formatAmount(transaction.discount)}',
                      width,
                      valueColor: (transaction.discount ?? 0) > 0
                          ? Colors.red
                          : null,
                    ),
                    _detailItem(
                      'Taxable Amt',
                      '₹${_formatAmount(transaction.taxableAmount)}',
                      width,
                    ),
                    _detailItem(
                      'Exempted',
                      '₹${_formatAmount(transaction.exempted)}',
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 5: Tax & Round Off
                Row(
                  children: [
                    _detailItem(
                      'Tax Amount',
                      '₹${_formatAmount(transaction.taxAmount)}',
                      width,
                    ),
                    _detailItem(
                      'Round Off',
                      '₹${_formatAmount(transaction.roundOff)}',
                      width,
                    ),
                    _detailItem(
                      'Cash Discount',
                      '₹${_formatAmount(transaction.cashDiscount)}',
                      width,
                      valueColor: (transaction.cashDiscount ?? 0) > 0
                          ? Colors.red
                          : null,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 6: Payment Amounts
                Row(
                  children: [
                    _detailItem(
                      'Cash Amount',
                      '₹${_formatAmount(transaction.cashAmount)}',
                      width,
                      valueColor: (transaction.cashAmount ?? 0) > 0
                          ? AppColors.green
                          : null,
                    ),
                    _detailItem(
                      'Card Amount',
                      '₹${_formatAmount(transaction.cardAmount)}',
                      width,
                      valueColor: (transaction.cardAmount ?? 0) > 0
                          ? AppColors.primaryBlueColor
                          : null,
                    ),
                    _detailItem(
                      'Credit Amount',
                      '₹${_formatAmount(transaction.creditAmount)}',
                      width,
                      valueColor: (transaction.creditAmount ?? 0) > 0
                          ? AppColors.yellow
                          : null,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 7: UPI Amount
                Row(
                  children: [
                    _detailItem(
                      'UPI Amount',
                      '₹${_formatAmount(transaction.upiAmount)}',
                      width,
                      valueColor: (transaction.upiAmount ?? 0) > 0
                          ? Colors.purple
                          : null,
                    ),
                    const Expanded(child: SizedBox()),
                    const Expanded(child: SizedBox()),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 8: Bill Amount (highlighted)
                Container(
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.01,
                    horizontal: width * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.green.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Bill Amount',
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: '₹${_formatAmount(transaction.billAmount)}',
                        style: appTextStyle(
                          14,
                          FontWeight.w700,
                          AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ── Area Wise Table Header ─────────────────────────────────────────────
  Widget _buildAreaWiseTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.03,
        vertical: width * 0.025,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          _headerCell('Area', flex: 3, width: width),
          _headerCell('Customers', flex: 2, width: width, align: TextAlign.center),
          _headerCell('Qty', flex: 2, width: width, align: TextAlign.right),
          _headerCell('Amount', flex: 3, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  // ── Area Wise Row ─────────────────────────────────────────────────────
  Widget _buildAreaWiseRow(
    AreaWiseData area,
    int index,
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    final isExpanded = controller.expandedIndex == index;

    return Column(
      children: [
        // Area Summary Row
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
                // Area Name
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      Icon(
                        isExpanded ? Icons.expand_less : Icons.expand_more,
                        size: 18,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: AppText(
                          text: area.areaName ?? '-',
                          style: appTextStyle(
                            isTablet ? 13.0 : 11.0,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                // Customer Count
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '${area.customers?.length ?? 0}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Qty
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '${_formatAmount(area.totalQty)}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                // Total Amount
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: '₹${_formatAmount(area.totalAmount)}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w700,
                      AppColors.green,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Expanded: Customer → Items
        if (isExpanded && area.customers != null)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.02,
              vertical: height * 0.008,
            ),
            decoration: BoxDecoration(
              color: AppColors.lightGrey.withOpacity(0.5),
              border: Border(
                bottom: BorderSide(color: AppColors.borderColor, width: 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final customer in area.customers!)
                  _buildAreaCustomerCard(customer, height, width, isTablet),

                // Area totals
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.01,
                    horizontal: width * 0.03,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.primaryBlueColor.withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Area Total',
                        style: appTextStyle(
                          12,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      Row(
                        children: [
                          AppText(
                            text: 'Qty: ${_formatAmount(area.totalQty)}',
                            style: appTextStyle(
                              11,
                              FontWeight.w600,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          SizedBox(width: width * 0.04),
                          AppText(
                            text: '₹${_formatAmount(area.totalAmount)}',
                            style: appTextStyle(
                              12,
                              FontWeight.w700,
                              AppColors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildAreaCustomerCard(
    AreaWiseCustomer customer,
    double height,
    double width,
    bool isTablet,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: height * 0.008),
      padding: EdgeInsets.all(width * 0.025),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.borderColor.withOpacity(0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer header
          Row(
            children: [
              Icon(Icons.person_outline, size: 16, color: AppColors.primaryBlueColor),
              const SizedBox(width: 6),
              Expanded(
                child: AppText(
                  text: customer.customerName ?? '-',
                  style: appTextStyle(
                    isTablet ? 13.0 : 12.0,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ),
              if (customer.mobileNumber != null &&
                  customer.mobileNumber!.isNotEmpty)
                AppText(
                  text: customer.mobileNumber!,
                  style: appTextStyle(
                    10,
                    FontWeight.w400,
                    AppColors.mediumGrey,
                  ),
                ),
            ],
          ),
          SizedBox(height: height * 0.006),

          // Items table header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.02,
              vertical: height * 0.005,
            ),
            decoration: BoxDecoration(
              color: AppColors.lightGrey,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: AppText(
                    text: 'Item',
                    style: appTextStyle(9, FontWeight.w600, AppColors.mediumGrey),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: 'Qty',
                    style: appTextStyle(9, FontWeight.w600, AppColors.mediumGrey),
                    textAlign: TextAlign.right,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: 'Amount',
                    style: appTextStyle(9, FontWeight.w600, AppColors.mediumGrey),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),

          // Item rows
          if (customer.items != null)
            for (final item in customer.items!)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.02,
                  vertical: height * 0.004,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: item.variantName != null &&
                                    item.variantName!.isNotEmpty
                                ? '${item.itemName ?? '-'} (${item.variantName})'
                                : item.itemName ?? '-',
                            style: appTextStyle(
                              isTablet ? 11.0 : 10.0,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (item.hsnCode != null && item.hsnCode!.isNotEmpty)
                            AppText(
                              text: 'HSN: ${item.hsnCode}',
                              style: appTextStyle(
                                8,
                                FontWeight.w400,
                                AppColors.mediumGrey,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: AppText(
                        text: '${_formatAmount(item.qty)}',
                        style: appTextStyle(
                          isTablet ? 11.0 : 10.0,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: AppText(
                        text: '₹${_formatAmount(item.amount)}',
                        style: appTextStyle(
                          isTablet ? 11.0 : 10.0,
                          FontWeight.w700,
                          AppColors.green,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              ),

          // Customer total
          Container(
            margin: EdgeInsets.only(top: height * 0.004),
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.02,
              vertical: height * 0.005,
            ),
            decoration: BoxDecoration(
              color: AppColors.green.withOpacity(0.05),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  text: 'Customer Total',
                  style: appTextStyle(10, FontWeight.w600, AppColors.mediumGrey),
                ),
                Row(
                  children: [
                    AppText(
                      text: 'Qty: ${_formatAmount(customer.totalQty)}',
                      style: appTextStyle(
                        10,
                        FontWeight.w600,
                        AppColors.primaryBlueColor,
                      ),
                    ),
                    SizedBox(width: width * 0.03),
                    AppText(
                      text: '₹${_formatAmount(customer.totalAmount)}',
                      style: appTextStyle(
                        10,
                        FontWeight.w700,
                        AppColors.green,
                      ),
                    ),
                  ],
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

  Widget _buildEmptyState(
    double height,
    double width,
    SalesReportController controller,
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
            text: hasReportSelected ? 'No sales found' : 'Select a Report Type',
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
    if (date == null) return '-';
    return DateFormat('dd MMM yy').format(date);
  }

  String _formatAmount(num? amount) {
    if (amount == null) return '0';
    if (amount == amount.toInt()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2);
  }

  String _formatDateTime(String? value) {
    if (value == null || value.isEmpty) return '-';
    try {
      return DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(value));
    } catch (_) {
      return value;
    }
  }

  // ── Area Wise Summary Table Header ──────────────────────────────────────
  Widget _buildAreaWiseSummaryTableHeader(double width) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.03,
        vertical: width * 0.025,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          _headerCell('Area', flex: 3, width: width),
          _headerCell('Items', flex: 2, width: width, align: TextAlign.center),
          _headerCell('Total Qty', flex: 2, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  // ── Area Wise Summary Row ───────────────────────────────────────────────
  Widget _buildAreaWiseSummaryRow(
    AreaWiseSummaryData area,
    int index,
    double height,
    double width,
    SalesReportController controller,
    bool isTablet,
  ) {
    final isExpanded = controller.expandedIndex == index;

    return Column(
      children: [
        // Area Summary Row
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
                // Area Name
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      Icon(
                        isExpanded ? Icons.expand_less : Icons.expand_more,
                        size: 18,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: AppText(
                          text: area.areaName ?? '-',
                          style: appTextStyle(
                            isTablet ? 13.0 : 11.0,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                // Items Count
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '${area.items?.length ?? 0}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Total Qty
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: '${_formatAmount(area.totalQty)}',
                    style: appTextStyle(
                      isTablet ? 13.0 : 11.0,
                      FontWeight.w700,
                      AppColors.green,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Expanded: Items list
        if (isExpanded && area.items != null)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.02,
              vertical: height * 0.008,
            ),
            decoration: BoxDecoration(
              color: AppColors.lightGrey.withOpacity(0.5),
              border: Border(
                bottom: BorderSide(color: AppColors.borderColor, width: 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Items table header
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.02,
                    vertical: height * 0.005,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: AppText(
                          text: 'Item',
                          style: appTextStyle(9, FontWeight.w600, AppColors.mediumGrey),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: AppText(
                          text: 'HSN',
                          style: appTextStyle(9, FontWeight.w600, AppColors.mediumGrey),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: AppText(
                          text: 'Qty',
                          style: appTextStyle(9, FontWeight.w600, AppColors.mediumGrey),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),

                // Item rows
                for (final item in area.items!)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.02,
                      vertical: height * 0.005,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: AppText(
                            text: item.variantName != null &&
                                    item.variantName!.isNotEmpty
                                ? '${item.itemName ?? '-'} (${item.variantName})'
                                : item.itemName ?? '-',
                            style: appTextStyle(
                              isTablet ? 11.0 : 10.0,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: AppText(
                            text: item.hsnCode ?? '-',
                            style: appTextStyle(
                              isTablet ? 11.0 : 10.0,
                              FontWeight.w400,
                              AppColors.mediumGrey,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: AppText(
                            text: '${_formatAmount(item.qty)}',
                            style: appTextStyle(
                              isTablet ? 11.0 : 10.0,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Area total
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.01,
                    horizontal: width * 0.03,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.primaryBlueColor.withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Area Total',
                        style: appTextStyle(
                          12,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: 'Qty: ${_formatAmount(area.totalQty)}',
                        style: appTextStyle(
                          12,
                          FontWeight.w700,
                          AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
