import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/views/reports_screens/stock_report_screen/controller/stock_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/stock_report_screen/widgets/stock_report_filter_dialog.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/closing_stock_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/negative_stock_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_manufaturer_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_history_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_category_report_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class StockReportScreen extends StatefulWidget {
  const StockReportScreen({super.key});

  @override
  State<StockReportScreen> createState() => _StockReportScreenState();
}

class _StockReportScreenState extends State<StockReportScreen> {
  @override
  void initState() {
    super.initState();
    // Reset all data when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StockReportController>().resetAll();
    });
  }

  Future<void> _showFilterDialog({bool isInitial = false}) async {
    final controller = context.read<StockReportController>();

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      isDismissible: !isInitial,
      enableDrag: !isInitial,
      backgroundColor: Colors.transparent,
      builder: (context) => StockFilterDialog(
        isInitial: isInitial,
        reportType: controller.selectedReportType,
        initialFromDate: controller.fromDate,
        initialToDate: controller.toDate,
        initialBranchId: controller.selectedBranchId,
        initialCategoryId: controller.selectedCategoryId,
        initialCategoryName: controller.selectedCategoryName,
        initialManufacturerId: controller.selectedManufacturerId,
        initialManufacturerName: controller.selectedManufacturerName,
        initialProductId: controller.selectedProductId,
        initialProductName: controller.selectedProductName,
        initialIncludeZeroStock: controller.includeZeroStock,
        initialQuickOption: controller.selectedQuickOption,
      ),
    );

    if (result != null) {
      if (result['reset'] == true) {
        controller.clearFilters();
        controller.clearData();
        return;
      }
      controller.setFilters(
        fromDate: result['fromDate'],
        toDate: result['toDate'],
        branchId: result['branchId'],
        categoryId: result['categoryId'],
        categoryName: result['categoryName'],
        manufacturerId: result['manufacturerId'],
        manufacturerName: result['manufacturerName'],
        productId: result['productId'],
        productName: result['productName'],
        includeZeroStock: result['includeZeroStock'] ?? false,
        quickOption: result['quickOption'] ?? '',
      );
      if (!mounted) return;
      controller.fetchReportData(
        context: context,
        fromDate: result['fromDate'],
        toDate: result['toDate'],
        branchId: result['branchId'],
        categoryId: result['categoryId'],
        manufacturerId: result['manufacturerId'],
        productId: result['productId'],
        includeZeroStock: result['includeZeroStock'] ?? false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final bool isTablet = size.shortestSide >= 600;
    final bool isLandscape = width > height;
    final double hPad = isTablet ? 24.0 : width * 0.04;
    final double iconSize = isTablet ? 22.0 : height * 0.023;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Stock Report',
        showBackButton: true,
        actions: [
          Consumer<StockReportController>(
            builder: (context, controller, child) {
              // Only show icons after report type is selected and has data
              if (controller.selectedReportType == null) {
                return const SizedBox.shrink();
              }

              // Check if there is data to export
              final hasData =
                  (controller.selectedReportType == 'Closing Stock' &&
                      controller.closingStockList.isNotEmpty) ||
                  (controller.selectedReportType == 'Stock Manufacture' &&
                      controller.stockManufactureList.isNotEmpty) ||
                  (controller.selectedReportType == 'Stock History' &&
                      controller.stockHistoryList.isNotEmpty) ||
                  (controller.selectedReportType == 'Stock Category' &&
                      controller.stockCategoryList.isNotEmpty) ||
                  (controller.selectedReportType == 'Negative Stock' &&
                      controller.negativeStockList.isNotEmpty);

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
                    onTap: _showFilterDialog,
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
      body: Consumer<StockReportController>(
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

                // Table Header (different for each report type)
                if (controller.selectedReportType == 'Closing Stock')
                  _buildClosingStockTableHeader(width, isTablet, hPad)
                else if (controller.selectedReportType == 'Stock Manufacture')
                  _buildStockManufactureTableHeader(width, isTablet, hPad)
                else if (controller.selectedReportType == 'Stock History')
                  _buildStockHistoryTableHeader(width, isTablet, hPad)
                else if (controller.selectedReportType == 'Stock Category')
                  _buildStockCategoryTableHeader(width, isTablet, hPad)
                else if (controller.selectedReportType == 'Negative Stock')
                  _buildNegativeStockTableHeader(width, isTablet, hPad),
              ],

              // Content List (different for each report type)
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

  Widget _buildSummaryHeader(
    double height,
    double width,
    StockReportController controller,
    bool isTablet,
    double hPad,
  ) {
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
                  padding: EdgeInsets.all(width * 0.025),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.inventory_2_outlined,
                    size: width * 0.045,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
                SizedBox(width: width * 0.025),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: 'Total Items',
                      style: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    AppText(
                      text: '${controller.totalItems}',
                      style: appTextStyle(
                        16,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Total display - different for Stock History and Negative Stock
          if (controller.selectedReportType == 'Stock History')
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppText(
                      text: 'Total Qty In',
                      style: appTextStyle(
                        10,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    AppText(
                      text:
                          '${NumberFormat('#,##,##0').format(controller.totalQuantityIn)}',
                      style: appTextStyle(13, FontWeight.w700, AppColors.green),
                    ),
                  ],
                ),
                SizedBox(width: width * 0.04),
                Container(
                  height: height * 0.04,
                  width: 1,
                  color: AppColors.borderColor,
                ),
                SizedBox(width: width * 0.04),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppText(
                      text: 'Total Qty Out',
                      style: appTextStyle(
                        10,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    AppText(
                      text:
                          '${NumberFormat('#,##,##0').format(controller.totalQuantityOut)}',
                      style: appTextStyle(
                        13,
                        FontWeight.w700,
                        AppColors.redColor,
                      ),
                    ),
                  ],
                ),
              ],
            )
          else if (controller.selectedReportType == 'Negative Stock')
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AppText(
                  text: 'Total Stock',
                  style: appTextStyle(
                    10,
                    FontWeight.w500,
                    AppColors.mediumGrey,
                  ),
                ),
                AppText(
                  text:
                      '${NumberFormat('#,##,##0').format(controller.totalQuantity)}',
                  style: appTextStyle(
                    13,
                    FontWeight.w700,
                    AppColors.redColor,
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Column(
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
                    AppText(
                      text:
                          '${NumberFormat('#,##,##0').format(controller.totalQuantity)}',
                      style: appTextStyle(
                        13,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(width: width * 0.04),
                Container(
                  height: height * 0.04,
                  width: 1,
                  color: AppColors.borderColor,
                ),
                SizedBox(width: width * 0.04),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppText(
                      text: 'Total Value',
                      style: appTextStyle(
                        10,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    AppText(
                      text:
                          '₹${NumberFormat('#,##,##0').format(controller.totalStockValue)}',
                      style: appTextStyle(13, FontWeight.w700, AppColors.green),
                    ),
                  ],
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
    StockReportController controller,
    bool isTablet,
    double hPad,
  ) {
    int count;
    switch (controller.selectedReportType) {
      case 'Closing Stock':
        count = controller.closingStockList.length;
        break;
      case 'Stock Manufacture':
        count = controller.stockManufactureList.length;
        break;
      case 'Stock History':
        count = controller.stockHistoryList.length;
        break;
      case 'Stock Category':
        count = controller.stockCategoryList.length;
        break;
      case 'Negative Stock':
        count = controller.negativeStockList.length;
        break;
      default:
        count = 0;
    }

    // Date display text based on report type
    String dateText;
    if (controller.selectedReportType == 'Stock History') {
      final fromStr = controller.fromDate != null
          ? _formatDateShort(controller.fromDate)
          : 'Start';
      final toStr = _formatDateShort(controller.toDate);
      dateText = '$fromStr - $toStr';
    } else {
      dateText = 'As of ${_formatDateShort(controller.toDate)}';
    }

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
              horizontal: width * 0.025,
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
                  Icons.calendar_today,
                  size: 12,
                  color: AppColors.primaryBlueColor,
                ),
                SizedBox(width: width * 0.015),
                AppText(
                  text: dateText,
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
                horizontal: width * 0.02,
                vertical: height * 0.006,
              ),
              decoration: BoxDecoration(
                color: AppColors.redColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.redColor, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.close, size: 12, color: AppColors.redColor),
                  SizedBox(width: width * 0.01),
                  AppText(
                    text: 'Clear',
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      AppColors.redColor,
                    ),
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

  Widget _buildClosingStockTableHeader(double width, bool isTablet, double hPad) {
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
          _headerCell('Item', flex: 4, width: width),
          _headerCell('Unit', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Qty', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Value', flex: 2, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  Widget _buildStockManufactureTableHeader(double width, bool isTablet, double hPad) {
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
          _headerCell('Sl.No', flex: 1, width: width),
          _headerCell('Item', flex: 3, width: width),
          _headerCell('Qty', flex: 1, width: width, align: TextAlign.center),
          _headerCell(
            'Stock Value',
            flex: 2,
            width: width,
            align: TextAlign.right,
          ),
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
    StockReportController controller,
    bool isTablet,
    double hPad,
  ) {
    switch (controller.selectedReportType) {
      case 'Closing Stock':
        return controller.closingStockList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.closingStockList.length,
                itemBuilder: (context, index) {
                  return _buildClosingStockRow(
                    controller.closingStockList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      case 'Stock Manufacture':
        return controller.stockManufactureList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.stockManufactureList.length,
                itemBuilder: (context, index) {
                  return _buildStockManufactureRow(
                    controller.stockManufactureList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      case 'Stock History':
        return controller.stockHistoryList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.stockHistoryList.length,
                itemBuilder: (context, index) {
                  return _buildStockHistoryRow(
                    controller.stockHistoryList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      case 'Stock Category':
        return controller.stockCategoryList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.stockCategoryList.length,
                itemBuilder: (context, index) {
                  return _buildStockCategoryRow(
                    controller.stockCategoryList[index],
                    index,
                    height,
                    width,
                    controller,
                    isTablet,
                    hPad,
                  );
                },
              );
      case 'Negative Stock':
        return controller.negativeStockList.isEmpty
            ? _buildEmptyState(height, width, controller)
            : ListView.builder(
                itemCount: controller.negativeStockList.length,
                itemBuilder: (context, index) {
                  return _buildNegativeStockRow(
                    controller.negativeStockList[index],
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

  Widget _buildNegativeStockTableHeader(
      double width, bool isTablet, double hPad) {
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
          _headerCell('Item', flex: 3, width: width),
          _headerCell('Category', flex: 2, width: width),
          _headerCell('Unit', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Stock', flex: 1, width: width, align: TextAlign.center),
          const SizedBox(width: 28),
        ],
      ),
    );
  }

  Widget _buildNegativeStockRow(
    NegativeStockDetail item,
    int index,
    double height,
    double width,
    StockReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final rowH = isTablet ? 14.0 : width * 0.03;
    final rowV = isTablet ? 16.0 : height * 0.012;

    return Column(
      children: [
        InkWell(
          onTap: () => controller.toggleExpandedIndex(index),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: rowH, vertical: rowV),
            decoration: BoxDecoration(
              color: isExpanded
                  ? AppColors.redColor.withOpacity(0.04)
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
                // Item Name
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.itemName ?? 'N/A',
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item.variantName != null &&
                          item.variantName!.isNotEmpty)
                        AppText(
                          text: item.variantName!,
                          style: appTextStyle(
                            10,
                            FontWeight.w600,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                    ],
                  ),
                ),
                // Category
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: item.category ?? '-',
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Unit
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: item.unit ?? '-',
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Stock (negative — red)
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${item.stock ?? 0}',
                    style: appTextStyle(
                      12,
                      FontWeight.w700,
                      AppColors.redColor,
                    ),
                    textAlign: TextAlign.center,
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
                    _detailItem('Sl No', '${item.slNo ?? 0}', width),
                    _detailItem('Item Code', item.itemCode ?? 'N/A', width),
                    _detailItem('Unit', item.unit ?? 'N/A', width),
                  ],
                ),
                SizedBox(height: height * 0.01),
                Row(
                  children: [
                    _detailItem(
                      'Stock',
                      '${item.stock ?? 0}',
                      width,
                      valueColor: AppColors.redColor,
                    ),
                    _detailItem(
                      'Sale Rate',
                      '₹${(item.saleRate ?? 0).toStringAsFixed(2)}',
                      width,
                    ),
                    _detailItem(
                      'P.Rate',
                      '₹${(item.purchaseRate ?? 0).toStringAsFixed(2)}',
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

  Widget _buildClosingStockRow(
    ClosingStockDetail item,
    int index,
    double height,
    double width,
    StockReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final rowH = isTablet ? 14.0 : width * 0.03;
    final rowV = isTablet ? 16.0 : height * 0.012;

    return Column(
      children: [
        InkWell(
          onTap: () {
            controller.toggleExpandedIndex(index);
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: rowH,
              vertical: rowV,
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
                // Item Name
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.itemName ?? 'N/A',
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item.variantName != null && item.variantName!.isNotEmpty)
                        AppText(
                          text: item.variantName!,
                          style: appTextStyle(
                            10,
                            FontWeight.w600,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                    ],
                  ),
                ),
                // Unit
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: item.unit ?? '',
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Quantity
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: (item.quantity ?? 0).toStringAsFixed(0),
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Stock Value
                Expanded(
                  flex: 2,
                  child: AppText(
                    text:
                        '₹${NumberFormat('#,##,##0.00').format(item.stockValue)}',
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
                    _detailItem('Sl No', '${item.slNo ?? 0}', width),
                    _detailItem('Item Code', item.itemCode ?? 'N/A', width),
                    _detailItem('Unit', item.unit ?? 'N/A', width),
                  ],
                ),
                SizedBox(height: height * 0.01),
                Row(
                  children: [
                    _detailItem(
                      'MRP',
                      '₹${(item.mrp ?? 0).toStringAsFixed(2)}',
                      width,
                    ),
                    _detailItem(
                      'P.Rate',
                      '₹${(item.pRate ?? 0).toStringAsFixed(2)}',
                      width,
                    ),
                    _detailItem(
                      'Stock Value',
                      '₹${NumberFormat('#,##,##0.00').format(item.stockValue)}',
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

  Widget _buildStockManufactureRow(
    StockManufacturerDetail item,
    int index,
    double height,
    double width,
    StockReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final rowH = isTablet ? 14.0 : width * 0.03;
    final rowV = isTablet ? 16.0 : height * 0.012;

    return Column(
      children: [
        InkWell(
          onTap: () {
            controller.toggleExpandedIndex(index);
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: rowH,
              vertical: rowV,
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
                // Sl No
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${item.slNo ?? index + 1}',
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                // Item Name
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.itemName ?? 'N/A',
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item.variantName != null && item.variantName!.isNotEmpty)
                        AppText(
                          text: item.variantName!,
                          style: appTextStyle(
                            10,
                            FontWeight.w600,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                    ],
                  ),
                ),
                // Qty
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${item.quantity ?? 0}',
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Stock Value
                Expanded(
                  flex: 2,
                  child: AppText(
                    text:
                        '₹${NumberFormat('#,##,##0').format(item.stockValue ?? 0)}',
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
                    _detailItem('Item Code', item.itemCode ?? 'N/A', width),
                    _detailItem('Unit', item.unit ?? 'N/A', width),
                    _detailItem(
                      'P.Rate',
                      '₹${NumberFormat('#,##,##0.00').format(item.pRate ?? 0)}',
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.01),
                Row(
                  children: [
                    _detailItem('Quantity', '${item.quantity ?? 0}', width),
                    _detailItem(
                      'Stock Value',
                      '₹${NumberFormat('#,##,##0.00').format(item.stockValue ?? 0)}',
                      width,
                      valueColor: AppColors.green,
                    ),
                    const Expanded(child: SizedBox()),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildStockHistoryTableHeader(double width, bool isTablet, double hPad) {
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
          _headerCell('Type', flex: 2, width: width),
          _headerCell('Invoice', flex: 2, width: width),
          _headerCell('In', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Out', flex: 1, width: width, align: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildStockHistoryRow(
    StockHistoryDetail item,
    int index,
    double height,
    double width,
    StockReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;

    String formattedDate = 'N/A';
    if (item.invoiceDate != null) {
      try {
        final date = DateTime.parse(item.invoiceDate!);
        formattedDate = DateFormat('dd/MM/yy').format(date);
      } catch (_) {
        formattedDate = 'N/A';
      }
    }

    // Color based on invoice type
    Color typeColor;
    switch (item.invoiceType?.toLowerCase()) {
      case 'sales':
        typeColor = AppColors.redColor;
        break;
      case 'salesreturn':
        typeColor = AppColors.green;
        break;
      case 'localpurchase':
        typeColor = AppColors.green;
        break;
      case 'purchasereturn':
        typeColor = AppColors.redColor;
        break;
      default:
        typeColor = AppColors.primaryTextColor;
    }

    return Column(
      children: [
        InkWell(
          onTap: () {
            controller.toggleExpandedIndex(index);
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isTablet ? 14.0 : width * 0.03,
              vertical: isTablet ? 16.0 : height * 0.012,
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
                      11,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                // Type
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: item.invoiceType ?? 'N/A',
                    style: appTextStyle(11, FontWeight.w600, typeColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Invoice No
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: item.invoiceNo ?? 'N/A',
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Qty In
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${item.quantityIn ?? 0}',
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      (item.quantityIn ?? 0) > 0
                          ? AppColors.green
                          : AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Qty Out
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${item.quantityOut ?? 0}',
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      (item.quantityOut ?? 0) > 0
                          ? AppColors.redColor
                          : AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.center,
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
                    _detailItem('Party', item.party ?? 'N/A', width),
                    _detailItem('Invoice No', item.invoiceNo ?? 'N/A', width),
                    _detailItem('Type', item.invoiceType ?? 'N/A', width),
                  ],
                ),
                SizedBox(height: height * 0.01),
                Row(
                  children: [
                    _detailItem(
                      'Qty In',
                      '${item.quantityIn ?? 0}',
                      width,
                      valueColor: AppColors.green,
                    ),
                    _detailItem(
                      'Qty Out',
                      '${item.quantityOut ?? 0}',
                      width,
                      valueColor: AppColors.redColor,
                    ),
                    const Expanded(child: SizedBox()),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildStockCategoryTableHeader(double width, bool isTablet, double hPad) {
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
          _headerCell('Item', flex: 4, width: width),
          _headerCell('Unit', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Qty', flex: 1, width: width, align: TextAlign.center),
          _headerCell('Value', flex: 2, width: width, align: TextAlign.right),
        ],
      ),
    );
  }

  Widget _buildStockCategoryRow(
    StockCategoryDetail item,
    int index,
    double height,
    double width,
    StockReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;

    return Column(
      children: [
        InkWell(
          onTap: () {
            controller.toggleExpandedIndex(index);
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isTablet ? 14.0 : width * 0.03,
              vertical: isTablet ? 16.0 : height * 0.012,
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
                // Item Name
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.itemName ?? 'N/A',
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item.variantName != null && item.variantName!.isNotEmpty)
                        AppText(
                          text: item.variantName!,
                          style: appTextStyle(
                            10,
                            FontWeight.w600,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      AppText(
                        text: item.itemCode ?? '',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Unit
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: item.unit ?? '',
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Quantity
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: (item.quantity ?? 0).toStringAsFixed(0),
                    style: appTextStyle(
                      12,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Stock Value
                Expanded(
                  flex: 2,
                  child: AppText(
                    text:
                        '₹${NumberFormat('#,##,##0.00').format(item.stockValue)}',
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
                    _detailItem('Sl No', '${item.slNo ?? 0}', width),
                    _detailItem('Item Code', item.itemCode ?? 'N/A', width),
                    _detailItem('Unit', item.unit ?? 'N/A', width),
                  ],
                ),
                SizedBox(height: height * 0.01),
                Row(
                  children: [
                    _detailItem('Quantity', '${item.quantity ?? 0}', width),
                    _detailItem(
                      'P.Rate',
                      '₹${(item.pRate ?? 0).toStringAsFixed(2)}',
                      width,
                    ),
                    _detailItem(
                      'Stock Value',
                      '₹${NumberFormat('#,##,##0.00').format(item.stockValue)}',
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
              FontWeight.w600,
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
    StockReportController controller,
  ) {
    final bool hasReportSelected = controller.selectedReportType != null;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasReportSelected
                ? Icons.inventory_2_outlined
                : Icons.analytics_outlined,
            size: height * 0.08,
            color: AppColors.mediumGrey.withOpacity(0.4),
          ),
          SizedBox(height: height * 0.015),
          AppText(
            text: hasReportSelected ? 'No Data Found' : 'Select Report Type',
            style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
          ),
          SizedBox(height: height * 0.005),
          AppText(
            text: hasReportSelected
                ? 'Try adjusting your filters or date range'
                : 'Choose a report type from the dropdown above',
            style: appTextStyle(
              12,
              FontWeight.w500,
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
