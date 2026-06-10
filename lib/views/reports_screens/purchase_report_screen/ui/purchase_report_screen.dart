import 'package:accounting_flutter/model/response_model/master_reponse_model/purchase_return_detail_report_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/controller/purchase_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/model/GetPurchaseCategoryDetails_model.dart'
    as categoryDetails;
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/model/GetPurchaseItemDetails_model.dart'
    as itemDetails;
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/model/GetPurchaseManufactorDetails_model.dart'
    as manufacturerDetails;
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/widgets/purchase_report_filter_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class PurchaseReportScreen extends StatefulWidget {
  const PurchaseReportScreen({super.key});


  @override
  State<PurchaseReportScreen> createState() => _PurchaseReportScreenState();
}

class _PurchaseReportScreenState extends State<PurchaseReportScreen> {
  Widget _buildPurchaseReturnDetailRow(
    double width,
    double height,
    PurchaseReturnDetailRow row,
    int index,
    PurchaseReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;

    String shortDate = '-';
    String fullDate = '-';
    if (row.invoiceDate != null) {
      try {
        final dt = DateTime.parse(row.invoiceDate!);
        shortDate = DateFormat('dd MMM yy').format(dt);
        fullDate = DateFormat('dd MMM yyyy').format(dt);
      } catch (_) {
        shortDate = row.invoiceDate!;
        fullDate = row.invoiceDate!;
      }
    }

    final invoiceNo = row.invoiceNo ?? '-';
    final vendor = row.vendor ?? '-';
    final productName = row.productName ?? '-';

    return GestureDetector(
      onTap: () => controller.toggleExpandedIndex(index),
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: hPad, vertical: height * 0.004),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isExpanded ? AppColors.primaryBlueColor : AppColors.borderColor,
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
                  Expanded(
                    flex: 3,
                    child: AppText(
                      text: invoiceNo,
                      style: appTextStyle(
                        width * 0.028,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: AppText(
                      text: shortDate,
                      style: appTextStyle(
                        width * 0.028,
                        FontWeight.w500,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: AppText(
                      text: vendor,
                      style: appTextStyle(
                        width * 0.028,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: AppText(
                      text: _formatCurrency(row.amount),
                      style: appTextStyle(
                        width * 0.03,
                        FontWeight.w700,
                        AppColors.primaryBlueColor,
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
                    _prdDetailRow('Invoice No', invoiceNo, width, height),
                    _prdDetailRow('Purchase Ref', row.purchaseInvoiceNo ?? '-', width, height),
                    _prdDetailRow('Date', fullDate, width, height),
                    _prdDetailRow('Vendor', vendor, width, height, isHighlight: true),
                    _prdDetailRow('Product', productName, width, height),
                    _prdDetailRow('MOP', row.mop ?? '-', width, height),
                    _prdDetailRow('Invoice Type', row.invoiceType ?? '-', width, height),
                    _prdDetailRow('Tax Type', row.taxType ?? '-', width, height),
                    if ((row.contactNo ?? '').isNotEmpty)
                      _prdDetailRow('Contact', row.contactNo!, width, height),
                    if ((row.address ?? '').isNotEmpty)
                      _prdDetailRow('Address', row.address!, width, height),
                    _prdDetailRow('Product Code', row.productCode ?? '-', width, height),
                    _prdDetailRow('Barcode', row.barcode ?? '-', width, height),
                    _prdDetailRow('Unit', row.unit ?? '-', width, height),
                    _prdDetailRow('Qty', '${row.quantity ?? 0}', width, height,
                        valueColor: AppColors.primaryBlueColor),
                    const SizedBox(height: 6),
                    _buildPrdAmountSection(row, width, height),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _prdDetailRow(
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
            style: appTextStyle(width * 0.03, FontWeight.w500, AppColors.mediumGrey),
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

  Widget _buildPrdAmountSection(PurchaseReturnDetailRow row, double width, double height) {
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
              Expanded(child: _prdAmountTile('Price', row.price ?? 0, AppColors.primaryTextColor, width)),
              SizedBox(width: width * 0.03),
              Expanded(child: _prdAmountTile('GST %', row.gstPercent ?? 0, AppColors.primaryBlueColor, width)),
            ],
          ),
          SizedBox(height: height * 0.008),
          Row(
            children: [
              Expanded(child: _prdAmountTile('Tax', row.tax ?? 0, AppColors.redColor, width)),
              SizedBox(width: width * 0.03),
              Expanded(child: _prdAmountTile('Net Amount', row.netAmount ?? 0, AppColors.green, width)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _prdAmountTile(String label, num amount, Color color, double width) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: width * 0.025, vertical: width * 0.015),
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
            style: appTextStyle(width * 0.025, FontWeight.w500, AppColors.mediumGrey),
          ),
          SizedBox(height: width * 0.01),
          AppText(
            text: label == 'GST %' ? '$amount%' : _formatCurrency(amount),
            style: appTextStyle(width * 0.032, FontWeight.w700, color),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Reset all data when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PurchaseReportController>().resetAll();
    });
  }

 Future<void> _showFilterDialog({bool isInitial = false}) async {
  final controller = context.read<PurchaseReportController>();
  final showItemFilter =
      controller.selectedReportType == 'Purchase Item Details';
  final showCategoryFilter =
      controller.selectedReportType == 'Purchase Category Details';
  final showManufacturerFilter =
      controller.selectedReportType == 'Purchase Manufacturer Details';

  final result = await showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    isDismissible: !isInitial,
    enableDrag: !isInitial,
    backgroundColor: Colors.transparent,
    builder: (context) => PurchaseReportFilterDialog(
      isInitial: isInitial,
      showItemFilter: showItemFilter,
      showCategoryFilter: showCategoryFilter,
      showManufacturerFilter: showManufacturerFilter,
      initialFromDate: controller.fromDate,
      initialToDate: controller.toDate,
      initialVendorName: controller.selectedVendorName,
      initialVendorId: controller.selectedVendorId,
      initialBranchId: controller.selectedBranchId,
      initialItemName: controller.selectedItemName,
      initialItemId: controller.selectedItemId,
      initialCategoryName: controller.selectedCategoryName,
      initialCategoryId: controller.selectedCategoryId,
      initialManufacturerName: controller.selectedManufacturerName,
      initialManufacturerId: controller.selectedManufacturerId,
    ),
  );

  if (result != null) {
    if (result['reset'] == true) {
      // Clear filters and data, then reopen the dialog so user stays on the filter sheet
      controller.clearFilters();
      controller.clearData();
      _showFilterDialog(isInitial: isInitial); // <-- reopen with cleared state
      return;
    }

    controller.setFilterDates(
      fromDate: result['fromDate'],
      toDate: result['toDate'],
    );
    controller.setSelectedVendor(
      name: result['vendorName'],
      vendorId: result['vendorId'],
    );
    controller.setSelectedBranch(branchId: result['branchId']);
    controller.setSelectedItem(
      name: result['itemName'],
      itemId: result['itemId'],
    );
    controller.setSelectedCategory(
      name: result['categoryName'],
      categoryId: result['categoryId'],
    );
    controller.setSelectedManufacturer(
      name: result['manufacturerName'],
      manufacturerId: result['manufacturerId'],
    );
    controller.fetchReportData(
      context: context,
      fromDate: result['fromDate'],
      toDate: result['toDate'],
      vendorId: result['vendorId'],
      branchId: result['branchId'],
      itemId: result['itemId'],
      categoryId: result['categoryId'],
      manufacturerId: result['manufacturerId'],
    );
  }
}

  String _formatCurrency(num? value) {
    if (value == null) return '₹0';
    final formatter = NumberFormat('#,##,###.##', 'en_IN');
    return '₹${formatter.format(value)}';
  }

  String _formatDateShort(DateTime? date) {
    if (date == null) return '';
    return DateFormat('dd MMM yy').format(date);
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
        title: 'Purchase Reports',
        showBackButton: true,
        actions: [
          Consumer<PurchaseReportController>(
            builder: (context, controller, child) {
              // Only show icons after report type is selected and has data
              if (controller.selectedReportType == null) {
                return const SizedBox.shrink();
              }

              // Check if there is data to export
              bool hasData;
              if (controller.selectedReportType == 'Purchase Item Details') {
                hasData = controller.purchaseItemDetailsList.isNotEmpty;
              } else if (controller.selectedReportType ==
                  'Purchase Category Details') {
                hasData = controller.purchaseCategoryDetailsList.isNotEmpty;
              } else if (controller.selectedReportType ==
                  'Purchase Manufacturer Details') {
                hasData = controller.purchaseManufacturerDetailsList.isNotEmpty;
              } else if (controller.selectedReportType ==
                  'Purchase Return Detail') {
                hasData = controller.purchaseReturnDetailRows.isNotEmpty;
              } else {
                hasData = controller.purchaseDaybookItems.isNotEmpty;
              }

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Download/Export button
                  if (hasData)
                    GestureDetector(
                      onTap: () {
                        controller.exportToExcel(context: context);
                      },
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
      body: Consumer<PurchaseReportController>(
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
                    ? const Center(child: SizedBox.shrink())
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
    PurchaseReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isItemDetails =
        controller.selectedReportType == 'Purchase Item Details';
    final isCategoryDetails =
        controller.selectedReportType == 'Purchase Category Details';
    final isManufacturerDetails =
        controller.selectedReportType == 'Purchase Manufacturer Details';
    final isPurchaseReturnDetail =
      controller.selectedReportType == 'Purchase Return Detail';
    final showQty =
      isItemDetails || isCategoryDetails || isManufacturerDetails || isPurchaseReturnDetail;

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
                  height: isTablet ? 48.0 : height * 0.05,
                  width: isTablet ? 48.0 : width * 0.11,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Image.asset(
                      AppAssets.purchase,
                      height: isTablet ? 24.0 : width * 0.05,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                SizedBox(width: isTablet ? 14.0 : width * 0.03),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: controller.selectedReportType ?? '',
                        style: appTextStyle(
                          isTablet ? 18 : 16,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      AppText(
                        text:
                            '${controller.totalTransactionsCount} Transaction(s)',
                        style: appTextStyle(
                          isTablet ? 13 : 12,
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
                  horizontal: isTablet ? 14.0 : width * 0.025,
                  vertical: isTablet ? 10.0 : height * 0.008,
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
                    SizedBox(height: height * 0.003),
                    AppText(
                      text: _formatCurrency(controller.totalPurchases),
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
              // Show Qty for Item/Category Details, Tax for Day Book
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.025,
                  vertical: height * 0.008,
                ),
                decoration: BoxDecoration(
                  color: showQty
                      ? AppColors.green.withOpacity(0.1)
                      : AppColors.redColor.withOpacity(0.1),
                  border: Border.all(
                    color: showQty ? AppColors.green : AppColors.redColor,
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppText(
                      text: showQty ? 'Qty' : 'Tax',
                      style: appTextStyle(
                        10,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    SizedBox(height: height * 0.003),
                    AppText(
                      text: showQty
                          ? '${isPurchaseReturnDetail ? controller.purchaseReturnDetailTotalQty : controller.totalQuantity}'
                          : _formatCurrency(controller.totalTaxPaid),
                      style: appTextStyle(
                        13,
                        FontWeight.w700,
                        showQty ? AppColors.green : AppColors.redColor,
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
    PurchaseReportController controller,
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
              horizontal: isTablet ? 14.0 : width * 0.03,
              vertical: isTablet ? 8.0 : height * 0.006,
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
            text: '${controller.totalTransactionsCount} results',
            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader(double width, PurchaseReportController controller, bool isTablet, double hPad) {
    final isItemDetails =
        controller.selectedReportType == 'Purchase Item Details';
    final isCategoryDetails =
        controller.selectedReportType == 'Purchase Category Details';
    final isManufacturerDetails =
        controller.selectedReportType == 'Purchase Manufacturer Details';
    final isPurchaseReturnDetail =
        controller.selectedReportType == 'Purchase Return Detail';
    final showItemColumn =
        isItemDetails || isCategoryDetails || isManufacturerDetails;

    if (isPurchaseReturnDetail) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: isTablet ? 14.0 : 12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          border: Border(bottom: BorderSide(color: AppColors.borderColor, width: 1)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: AppText(
                text: 'Invoice No',
                style: appTextStyle(isTablet ? 13 : 12, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            Expanded(
              flex: 3,
              child: AppText(
                text: 'Date',
                style: appTextStyle(isTablet ? 13 : 12, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            Expanded(
              flex: 3,
              child: AppText(
                text: 'Vendor',
                style: appTextStyle(isTablet ? 13 : 12, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            Expanded(
              flex: 3,
              child: AppText(
                text: 'Amount',
                style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      );
    }

    String middleColumnLabel;
    if (isCategoryDetails) {
      middleColumnLabel = 'Item / Category';
    } else if (isManufacturerDetails) {
      middleColumnLabel = 'Item / Manufacturer';
    } else if (isItemDetails) {
      middleColumnLabel = 'Item / Vendor';
    } else {
      middleColumnLabel = 'Party';
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: isTablet ? 14.0 : 12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: isTablet ? 160.0 : width * 0.22,
            child: AppText(
              text: isCategoryDetails ? 'Item' : 'Date',
              style: appTextStyle(isTablet ? 13 : 12, FontWeight.w600, AppColors.mediumGrey),
            ),
          ),
          Expanded(
            child: AppText(
              text: middleColumnLabel,
              style: appTextStyle(isTablet ? 13 : 12, FontWeight.w600, AppColors.mediumGrey),
            ),
          ),
          SizedBox(
            width: isTablet ? 160.0 : width * 0.2,
            child: AppText(
              text: showItemColumn ? 'Qty / Amount' : 'Amount',
              style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportContent(
    double height,
    double width,
    PurchaseReportController controller,
    bool isTablet,
    double hPad,
  ) {
    if (controller.selectedReportType == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 64,
              color: AppColors.mediumGrey.withOpacity(0.5),
            ),
            SizedBox(height: height * 0.02),
            AppText(
              text: 'Select a report type to view data',
              style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
            ),
          ],
        ),
      );
    }

    // Check based on report type
    final isItemDetails =
        controller.selectedReportType == 'Purchase Item Details';
    final isCategoryDetails =
        controller.selectedReportType == 'Purchase Category Details';
    final isManufacturerDetails =
        controller.selectedReportType == 'Purchase Manufacturer Details';
    final isPurchaseReturnDetail =
        controller.selectedReportType == 'Purchase Return Detail';
    bool hasData;
    if (isItemDetails) {
      hasData = controller.purchaseItemDetailsList.isNotEmpty;
    } else if (isCategoryDetails) {
      hasData = controller.purchaseCategoryDetailsList.isNotEmpty;
    } else if (isManufacturerDetails) {
      hasData = controller.purchaseManufacturerDetailsList.isNotEmpty;
    } else if (isPurchaseReturnDetail) {
      hasData = controller.purchaseReturnDetailRows.isNotEmpty;
    } else {
      hasData = controller.purchaseDaybookItems.isNotEmpty;
    }

    if (!hasData) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 64,
              color: AppColors.mediumGrey.withOpacity(0.5),
            ),
            SizedBox(height: height * 0.02),
            AppText(
              text: 'No data found',
              style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
            ),
            SizedBox(height: height * 0.01),
            AppText(
              text: 'Try adjusting your filters',
              style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
            ),
          ],
        ),
      );
    }

    // Build list based on report type
    if (isItemDetails) {
      return ListView.builder(
        padding: EdgeInsets.symmetric(vertical: height * 0.01),
        itemCount: controller.purchaseItemDetailsList.length,
        itemBuilder: (context, index) {
          final item = controller.purchaseItemDetailsList[index];
          return _buildItemDetailsRow(width, height, item, index, controller, isTablet, hPad);
        },
      );
    }

    if (isCategoryDetails) {
      return ListView.builder(
        padding: EdgeInsets.symmetric(vertical: height * 0.01),
        itemCount: controller.purchaseCategoryDetailsList.length,
        itemBuilder: (context, index) {
          final item = controller.purchaseCategoryDetailsList[index];
          return _buildCategoryDetailsRow(
            width, height, item, index, controller, isTablet, hPad,
          );
        },
      );
    }

    if (isManufacturerDetails) {
      return ListView.builder(
        padding: EdgeInsets.symmetric(vertical: height * 0.01),
        itemCount: controller.purchaseManufacturerDetailsList.length,
        itemBuilder: (context, index) {
          final item = controller.purchaseManufacturerDetailsList[index];
          return _buildManufacturerDetailsRow(
            width, height, item, index, controller, isTablet, hPad,
          );
        },
      );
    }

    if (isPurchaseReturnDetail) {
      return ListView.builder(
        padding: EdgeInsets.symmetric(vertical: height * 0.01),
        itemCount: controller.purchaseReturnDetailRows.length,
        itemBuilder: (context, index) {
          final row = controller.purchaseReturnDetailRows[index];
          return _buildPurchaseReturnDetailRow(width, height, row, index, controller, isTablet, hPad);
        },
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: height * 0.01),
      itemCount: controller.purchaseDaybookItems.length,
      itemBuilder: (context, index) {
        final item = controller.purchaseDaybookItems[index];
        return _buildDaybookItem(width, height, item, index, controller, isTablet, hPad);
      },
    );
  }

  Widget _buildDaybookItem(
    double width,
    double height,
    dynamic item,
    int index,
    PurchaseReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final rowH = isTablet ? 14.0 : width * 0.03;
    final rowV = isTablet ? 16.0 : height * 0.012;
    final dateW = isTablet ? 160.0 : width * 0.22;
    final amtW = isTablet ? 160.0 : width * 0.2;

    return Column(
      children: [
        // Main Row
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date column
                SizedBox(
                  width: dateW,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.invoiceDate != null
                            ? DateFormat('dd MMM').format(item.invoiceDate!)
                            : '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: item.invoiceNo ?? '-',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Party column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.vendorName ?? '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: item.invoiceType ?? '-',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Amount column
                SizedBox(
                  width: amtW,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: _formatCurrency(item.billAmount),
                        style: appTextStyle(
                          11,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: 'Tax: ${_formatCurrency(item.taxAmount)}',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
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
                    _detailItem('Invoice No', item.invoiceNo ?? '-', width),
                    _detailItem(
                      'Date',
                      item.invoiceDate != null
                          ? DateFormat('dd MMM yyyy').format(item.invoiceDate!)
                          : '-',
                      width,
                    ),
                    _detailItem('Vendor', item.vendorName ?? '-', width),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: Type & MOP
                Row(
                  children: [
                    _detailItem('Invoice Type', item.invoiceType ?? '-', width),
                    _detailItem('Payment Mode', item.mop ?? '-', width),
                    _detailItem('Tax Type', item.taxType ?? '-', width),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 3: Amount Details (highlighted)
                Container(
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.015,
                    horizontal: width * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.primaryBlueColor.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                     
                      
                     
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              AppText(
                                text: 'Tax Amount',
                                style: appTextStyle(
                                  10,
                                  FontWeight.w500,
                                  AppColors.mediumGrey,
                                ),
                              ),
                              AppText(
                                text: _formatCurrency(item.taxAmount),
                                style: appTextStyle(
                                  14,
                                  FontWeight.w700,
                                  AppColors.redColor,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              AppText(
                                text: 'Discount',
                                style: appTextStyle(
                                  10,
                                  FontWeight.w500,
                                  AppColors.mediumGrey,
                                ),
                              ),
                              AppText(
                                text: _formatCurrency(item.discount ?? 0),
                                style: appTextStyle(
                                  14,
                                  FontWeight.w700,
                                  Colors.orange,
                                ),
                              ),
                            ],
                          ),
                          
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              AppText(
                                text: 'Grand Total',
                                style: appTextStyle(
                                  10,
                                  FontWeight.w500,
                                  AppColors.mediumGrey,
                                ),
                              ),
                              AppText(
                                text: _formatCurrency(item.billAmount),
                                style: appTextStyle(
                                  14,
                                  FontWeight.w700,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                            ],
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

  Widget _buildItemDetailsRow(
    double width,
    double height,
    itemDetails.Item item,
    int index,
    PurchaseReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final rowH = isTablet ? 14.0 : width * 0.03;
    final rowV = isTablet ? 16.0 : height * 0.012;
    final dateW = isTablet ? 160.0 : width * 0.22;
    final amtW = isTablet ? 160.0 : width * 0.2;

    return Column(
      children: [
        // Main Row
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date column
                SizedBox(
                  width: dateW,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.invDate != null
                            ? DateFormat('dd MMM').format(item.invDate!)
                            : '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: item.invNo ?? '-',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Item / Vendor column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.variantName != null
                            ? '${item.itemName ?? '-'}(${item.variantName})'
                            : item.itemName ?? '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: item.vendorName ?? '-',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Qty column
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${item.quantity?.toStringAsFixed(0) ?? '0'}',
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Amount column
                SizedBox(
                  width: width * 0.2,
                  child: AppText(
                    text: _formatCurrency(item.totalAmount),
                    style: appTextStyle(
                      11,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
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
                      item.variantName != null
                          ? '${item.itemName ?? '-'}(${item.variantName})'
                          : item.itemName ?? '-',
                      width,
                    ),
                    _detailItem(
                      'Quantity',
                      '${item.quantity?.toStringAsFixed(0) ?? '0'}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: Invoice & Vendor
                Row(
                  children: [
                    _detailItem('Invoice No', item.invNo ?? '-', width),
                    _detailItem(
                      'Date',
                      item.invDate != null
                          ? DateFormat('dd MMM yyyy').format(item.invDate!)
                          : '-',
                      width,
                    ),
                    _detailItem('Vendor', item.vendorName ?? '-', width),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 3: Amount Details (highlighted)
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
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: 'Unit Price',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: _formatCurrency(item.price),
                            style: appTextStyle(
                              14,
                              FontWeight.w700,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          AppText(
                            text: 'Quantity',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: '${item.quantity?.toStringAsFixed(0) ?? '0'}',
                            style: appTextStyle(
                              14,
                              FontWeight.w700,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AppText(
                            text: 'Total Amount',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: _formatCurrency(item.totalAmount),
                            style: appTextStyle(
                              14,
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

  Widget _buildCategoryDetailsRow(
    double width,
    double height,
    categoryDetails.Item item,
    int index,
    PurchaseReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final rowH = isTablet ? 14.0 : width * 0.03;
    final rowV = isTablet ? 16.0 : height * 0.012;
    final dateW = isTablet ? 160.0 : width * 0.22;
    final amtW = isTablet ? 160.0 : width * 0.2;

    return Column(
      children: [
        // Main Row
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Item Code column
                SizedBox(
                  width: width * 0.22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.itemCode ?? '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: item.manufacturer?.isNotEmpty == true ? item.manufacturer! : 'NA',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Item / Category column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.variantName != null
                            ? '${item.itemName ?? '-'}(${item.variantName})'
                            : item.itemName ?? '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: item.category ?? '-',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Qty column
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${item.quantity?.toStringAsFixed(0) ?? '0'}',
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Amount column
                SizedBox(
                  width: width * 0.2,
                  child: AppText(
                    text: _formatCurrency(item.totalAmount),
                    style: appTextStyle(
                      11,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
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
                    _detailItem('Item Name', item.variantName != null ? '${item.itemName ?? '-'}(${item.variantName})' : item.itemName ?? '-', width),
                    _detailItem(
                      'Quantity',
                      '${item.quantity?.toStringAsFixed(0) ?? '0'}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: Category & Manufacturer
                Row(
                  children: [
                    _detailItem('Category', item.category ?? '-', width),
                    _detailItem(
                      'Manufacturer',
                      item.manufacturer?.isNotEmpty == true ? item.manufacturer! : 'NA',
                      width,
                    ),
                    _detailItem(
                      'Unit Price',
                      _formatCurrency(item.price),
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 3: Amount Details (highlighted)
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
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: 'Unit Price',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: _formatCurrency(item.price),
                            style: appTextStyle(
                              14,
                              FontWeight.w700,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          AppText(
                            text: 'Quantity',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: '${item.quantity?.toStringAsFixed(0) ?? '0'}',
                            style: appTextStyle(
                              14,
                              FontWeight.w700,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AppText(
                            text: 'Total Amount',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: _formatCurrency(item.totalAmount),
                            style: appTextStyle(
                              14,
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

  Widget _buildManufacturerDetailsRow(
    double width,
    double height,
    manufacturerDetails.Item item,
    int index,
    PurchaseReportController controller,
    bool isTablet,
    double hPad,
  ) {
    final isExpanded = controller.expandedIndex == index;
    final rowH = isTablet ? 14.0 : width * 0.03;
    final rowV = isTablet ? 16.0 : height * 0.012;
    final dateW = isTablet ? 160.0 : width * 0.22;
    final amtW = isTablet ? 160.0 : width * 0.2;

    return Column(
      children: [
        // Main Row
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Item Code column
                SizedBox(
                  width: width * 0.22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.itemCode ?? '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: item.category ?? '-',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Item / Manufacturer column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: item.variantName != null
                            ? '${item.itemName ?? '-'}(${item.variantName})'
                            : item.itemName ?? '-',
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: item.manufacturer?.isNotEmpty == true ? item.manufacturer! : 'NA',
                        style: appTextStyle(
                          9,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Qty column
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: '${item.quantity?.toStringAsFixed(0) ?? '0'}',
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // Amount column
                SizedBox(
                  width: width * 0.2,
                  child: AppText(
                    text: _formatCurrency(item.totalAmount),
                    style: appTextStyle(
                      11,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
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
                    _detailItem('Item Name', item.variantName != null ? '${item.itemName ?? '-'}(${item.variantName})' : item.itemName ?? '-', width),
                    _detailItem(
                      'Quantity',
                      '${item.quantity?.toStringAsFixed(0) ?? '0'}',
                      width,
                      valueColor: AppColors.primaryBlueColor,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 2: Category & Manufacturer
                Row(
                  children: [
                    _detailItem('Category', item.category ?? '-', width),
                    _detailItem(
                      'Manufacturer',
                      item.manufacturer?.isNotEmpty == true ? item.manufacturer! : 'NA',
                      width,
                    ),
                    _detailItem(
                      'Unit Price',
                      _formatCurrency(item.price),
                      width,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.012),
                // Row 3: Amount Details (highlighted)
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
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: 'Unit Price',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: _formatCurrency(item.price),
                            style: appTextStyle(
                              14,
                              FontWeight.w700,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          AppText(
                            text: 'Quantity',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: '${item.quantity?.toStringAsFixed(0) ?? '0'}',
                            style: appTextStyle(
                              14,
                              FontWeight.w700,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AppText(
                            text: 'Total Amount',
                            style: appTextStyle(
                              10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          AppText(
                            text: _formatCurrency(item.totalAmount),
                            style: appTextStyle(
                              14,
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

  // Detail item widget for expanded view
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
}
