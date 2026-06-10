import 'dart:io';
import 'package:accounting_flutter/database/app_database.dart' as db;
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/views/tools_screens/printer_configuration_screen/ui/printer_configuration_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'dart:convert';

class PurchaseOrderSuccessScreen extends StatefulWidget {
  final int purchaseOrderId;

  const PurchaseOrderSuccessScreen({
    super.key,
    required this.purchaseOrderId,
  });

  @override
  State<PurchaseOrderSuccessScreen> createState() =>
      _PurchaseOrderSuccessScreenState();
}

class _PurchaseOrderSuccessScreenState
    extends State<PurchaseOrderSuccessScreen> {
  Map<String, dynamic>? _orderData;
  GetStoreDetails? _storeDetails;
  bool _isLoading = true;
  final ThermalPrintService _thermalPrintService = ThermalPrintService();

  @override
  void initState() {
    super.initState();
    _thermalPrintService.init();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchOrderDetails();
      _fetchStoreDetails();
    });
  }

  Future<void> _fetchStoreDetails() async {
    if (OfflineManager.isOffline) {
      try {
        final localStore = await StoreDataDao(db.AppDatabase.instance).getFirstStore();
        if (localStore != null && mounted) {
          setState(() {
            _storeDetails = GetStoreDetails(
              id: localStore.id,
              storeName: localStore.storeName,
              phone: localStore.phone,
              email: localStore.email,
              gstin: localStore.gstin,
              logo: localStore.logo,
              address: localStore.address,
              city: localStore.city,
              state: localStore.state,
            );
          });
        }
      } catch (_) {}
      return;
    }
    try {
      final apiProvider = ApiProvider();
      final storeId = await SecureStorage.getStoreId();
      if (storeId != null && storeId.isNotEmpty) {
        final response = await apiProvider.get(
          "/api/StoreSetup/$storeId",
          requiresAuth: true,
        );
        if (mounted && response != null) {
          setState(() {
            _storeDetails = GetStoreDetails.fromJson(
              response is Map<String, dynamic> ? response : Map<String, dynamic>.from(response),
            );
          });
        }
      } else {
        final response = await apiProvider.get("/api/StoreSetup", requiresAuth: true);
        final jsonString = jsonEncode(response);
        final storeList = getStoreDetailsFromJson(jsonString);
        if (mounted && storeList.isNotEmpty) {
          setState(() {
            _storeDetails = storeList.first;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchOrderDetails() async {
    if (!mounted) return;
    final controller = context.read<PurchaseOrderController>();
    final data = await controller.getPurchaseOrderById(
      context: context,
      orderId: widget.purchaseOrderId,
    );
    if (mounted) {
      setState(() {
        _orderData = data;
        _isLoading = false;
      });
    }
  }

  String _fmtNum(dynamic value) {
    if (value == null) return '0.00';
    if (value is num) return value.toStringAsFixed(2);
    return value.toString();
  }

  static bool _isLocalFile(String path) {
    return path.startsWith('/data/') ||
        path.startsWith('/storage/') ||
        path.contains('/cache/') ||
        path.contains('/app_flutter/') ||
        (!path.startsWith('http://') &&
            !path.startsWith('https://') &&
            !path.startsWith('/'));
  }

  String _buildImageUrl(String imageUrl) {
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) return imageUrl;
    if (_isLocalFile(imageUrl)) return imageUrl;
    if (imageUrl.startsWith('/')) return '${ApiEndpoint.baseUrl}$imageUrl';
    return '${ApiEndpoint.baseUrl}/$imageUrl';
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    var height = mediaQuery.size.height;
    var width = mediaQuery.size.width;

    return WillPopScope(
      onWillPop: () async {
        Navigator.popUntil(context, (route) => route.isFirst);
        return false;
      },
      child: Scaffold(
        appBar: CustomAppBar(
          title: 'Purchase Order Summary',
          showBackButton: false,
          centerTitle: true,
        ),
        body: _isLoading
            ? const SizedBox.shrink()
            : _orderData == null
                ? _buildErrorState(width, height)
                : _buildInvoiceContent(width, height),
      ),
    );
  }

  // ==================== Error State ====================

  Widget _buildErrorState(double width, double height) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Colors.red),
          SizedBox(height: height * 0.02),
          AppText(
            text: 'Failed to load order data',
            style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor),
          ),
          SizedBox(height: height * 0.02),
          ElevatedButton(
            onPressed: () {
              Navigator.popUntil(context, (route) => route.isFirst);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
            ),
            child: AppText(
              text: 'Go to Home',
              style: appTextStyle(14, FontWeight.w600, Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== Invoice Content ====================

  Widget _buildInvoiceContent(double width, double height) {
    final mediaQuery = MediaQuery.of(context);
    final bool isTablet = mediaQuery.size.width >= 600;
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;

    final order = _orderData!;
    final items = (order['purchaseOrderItems'] as List<dynamic>?) ?? [];
    final orderNumber = order['orderNumber'] ?? 'N/A';
    final vendorName = order['vendorName'] ?? 'N/A';
    final branchName = order['branchName'] ?? 'N/A';
    final remarks = order['remarks'] ?? '';
    final isConverted = order['isConverted'] == true;

    // Parse order date
    String orderDate = 'N/A';
    if (order['orderDate'] != null) {
      try {
        final date = DateTime.parse(order['orderDate'].toString());
        orderDate = DateFormat('dd-MM-yyyy').format(date);
      } catch (_) {
        orderDate = order['orderDate'].toString();
      }
    }

    // Amounts
    final subTotal = (order['subTotal'] ?? 0);
    final discountAmount = (order['discountAmount'] ?? 0);
    final taxAmount = (order['taxAmount'] ?? 0);
    final grandTotal = (order['grandTotal'] ?? 0);
    final sgstAmount = (order['sgstAmount'] ?? 0);
    final cgstAmount = (order['cgstAmount'] ?? 0);
    final igstAmount = (order['igstAmount'] ?? 0);
    final taxType = order['taxType'];

    // Calculate gross total (subTotal + discount)
    final grossTotal = (subTotal is num ? subTotal.toDouble() : 0.0) +
        (discountAmount is num ? discountAmount.toDouble() : 0.0);

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? (isLandscape ? 80 : 40) : width * 0.05,
          vertical: isTablet ? 20 : height * 0.02,
        ),
        child: Column(
          children: [
            // Success Animation
            Lottie.asset(
              'assets/animation/Success.json',
              width: 120,
              height: 120,
              repeat: true,
            ),

            // Invoice Card
            Container(
              padding: EdgeInsets.all(height * 0.02),
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Center(
                    child: AppText(
                      text: 'Purchase Order',
                      style: appTextStyle(
                        16,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.015),
                  Center(
                    child: AppText(
                      text: orderNumber,
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryBlueColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  Divider(color: AppColors.lightGrey, thickness: 1),
                  SizedBox(height: height * 0.02),

                  // Order Details
                  _buildDetailRow('Order Date', orderDate),
                  SizedBox(height: height * 0.01),
                  _buildDetailRow('Vendor', vendorName),
                  SizedBox(height: height * 0.01),
                  _buildDetailRow('Branch', branchName),
                  SizedBox(height: height * 0.01),
                  _buildDetailRow(
                    'Status',
                    isConverted ? 'Converted' : 'Pending',
                  ),
                  if (remarks.isNotEmpty) ...[
                    SizedBox(height: height * 0.01),
                    _buildDetailRow('Remarks', remarks),
                  ],

                  SizedBox(height: height * 0.02),
                  Divider(color: AppColors.lightGrey, thickness: 1),
                  SizedBox(height: height * 0.02),

                  // Items Section
                  AppText(
                    text: 'Order Items',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.015),

                  if (items.isNotEmpty)
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index] as Map<String, dynamic>;
                        return _buildItemCard(item, height);
                      },
                    )
                  else
                    AppText(
                      text: 'No items',
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryTextColor,
                      ),
                    ),

                  SizedBox(height: height * 0.02),
                  Divider(color: AppColors.lightGrey, thickness: 1),
                  SizedBox(height: height * 0.02),

                  // Amount Summary
                  _buildAmountRow(
                    'Gross Total',
                    '₹${grossTotal.toStringAsFixed(2)}',
                    FontWeight.w500,
                  ),
                  SizedBox(height: height * 0.01),
                  _buildAmountRow(
                    'Taxable Amount',
                    '₹${_fmtNum(subTotal)}',
                    FontWeight.w500,
                  ),
                  SizedBox(height: height * 0.01),
                  _buildAmountRow(
                    'Discount',
                    '-₹${_fmtNum(discountAmount)}',
                    FontWeight.w500,
                    color: Colors.red,
                  ),
                  SizedBox(height: height * 0.01),
                  _buildAmountRow(
                    'Tax Amount',
                    '₹${_fmtNum(taxAmount)}',
                    FontWeight.w500,
                  ),
                  SizedBox(height: height * 0.01),
                  // Show CGST and SGST only when taxType is GST
                  if (taxType?.toString().toUpperCase() == 'GST') ...[
                    _buildAmountRow(
                      'CGST',
                      '₹${_fmtNum(cgstAmount)}',
                      FontWeight.w500,
                    ),
                    SizedBox(height: height * 0.01),
                    _buildAmountRow(
                      'SGST',
                      '₹${_fmtNum(sgstAmount)}',
                      FontWeight.w500,
                    ),
                  ],
                  // Show IGST only when taxType is IGST
                  if (taxType?.toString().toUpperCase() == 'IGST') ...[
                    _buildAmountRow(
                      'IGST',
                      '₹${_fmtNum(igstAmount)}',
                      FontWeight.w500,
                    ),
                  ],
                  SizedBox(height: height * 0.015),

                  // Grand Total Box
                  Container(
                    padding: EdgeInsets.symmetric(
                      vertical: height * 0.015,
                      horizontal: width * 0.02,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppText(
                          text: 'Grand Total',
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                        AppText(
                          text: '₹${_fmtNum(grandTotal)}',
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: height * 0.03),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.popUntil(
                              context,
                              (route) => route.isFirst,
                            );
                          },
                          icon: Icon(
                            Icons.close,
                            color: AppColors.primaryBlueColor,
                            size: 18,
                          ),
                          label: AppText(
                            text: 'Close',
                            style: appTextStyle(
                              14,
                              FontWeight.w600,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: AppColors.primaryBlueColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: EdgeInsets.symmetric(
                              vertical: height * 0.018,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: width * 0.03),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _printThermalReceipt,
                          icon: Icon(
                            Icons.print,
                            color: Colors.white,
                            size: 18,
                          ),
                          label: AppText(
                            text: 'Print',
                            style: appTextStyle(
                              14,
                              FontWeight.w600,
                              Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlueColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: EdgeInsets.symmetric(
                              vertical: height * 0.018,
                            ),
                          ),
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
    );
  }

  // ==================== Item Card ====================

  Widget _buildItemCard(Map<String, dynamic> item, double height) {
    final itemName = item['itemName'] ?? 'N/A';
    final variantName = item['variantName'];
    final itemImageUrl = item['itemImageUrl'];
    final quantity = item['quantity'] ?? 0;
    final rate = item['rate'] ?? 0;
    final taxPercent = item['taxPercent'];
    final discountPercent = item['discountPercent'];
    final lineTotal = item['lineTotal'] ?? 0;
    final purchaseTaxInclusive = item['purchaseTaxInclusive'] == true;
    final width = MediaQuery.of(context).size.width;

    return Padding(
      padding: EdgeInsets.only(bottom: height * 0.015),
      child: Container(
        padding: EdgeInsets.all(height * 0.012),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          border: Border.all(color: AppColors.lightGrey, width: 1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item Image
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: (itemImageUrl != null && itemImageUrl.toString().isNotEmpty)
                  ? _isLocalFile(itemImageUrl.toString())
                      ? Image.file(
                          File(itemImageUrl.toString()),
                          width: width * 0.13,
                          height: width * 0.13,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            width: width * 0.13,
                            height: width * 0.13,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.inventory_2_outlined,
                              color: AppColors.primaryBlueColor.withOpacity(0.4),
                              size: 24,
                            ),
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: _buildImageUrl(itemImageUrl.toString()),
                          width: width * 0.13,
                          height: width * 0.13,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) => Container(
                            width: width * 0.13,
                            height: width * 0.13,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.inventory_2_outlined,
                              color: AppColors.primaryBlueColor.withOpacity(0.4),
                              size: 24,
                            ),
                          ),
                        )
                  : Container(
                      width: width * 0.13,
                      height: width * 0.13,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        color: AppColors.primaryBlueColor.withOpacity(0.4),
                        size: 24,
                      ),
                    ),
            ),
            SizedBox(width: width * 0.025),
            // Item Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Item Name and Quantity
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: AppText(
                          text: variantName != null
                              ? '${itemName.toString().capitalizeFirst()}-${variantName.toString().capitalizeFirst()}'
                              : itemName.toString().capitalizeFirst(),
                          style: appTextStyle(
                            12,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      AppText(
                        text: 'Qty: ${quantity.toString()}',
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.008),
                  // Rate, Tax, Discount Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Rate: ₹${_fmtNum(rate)}',
                        style: appTextStyle(
                          11,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      AppText(
                        text: 'Tax: ${taxPercent != null ? (taxPercent is num ? taxPercent.toStringAsFixed(1) : taxPercent.toString()) : '0'}%',
                        style: appTextStyle(
                          11,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      AppText(
                        text: 'Disc: ${discountPercent != null ? (discountPercent is num ? discountPercent.toStringAsFixed(1) : discountPercent.toString()) : '0'}%',
                        style: appTextStyle(11, FontWeight.w500, Colors.red),
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.008),
                  // Line Total
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: purchaseTaxInclusive
                            ? 'Tax Inclusive'
                            : 'Tax Exclusive',
                        style: appTextStyle(
                          10,
                          FontWeight.w500,
                          purchaseTaxInclusive ? Colors.purple : Colors.orange,
                        ),
                      ),
                      AppText(
                        text: 'Total: ₹${_fmtNum(lineTotal)}',
                        style: appTextStyle(12, FontWeight.w700, Colors.green[700]!),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== Helper Widgets ====================

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
        ),
        Flexible(
          child: AppText(
            text: value,
            style: appTextStyle(
              12,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Widget _buildAmountRow(
    String label,
    String amount,
    FontWeight fontWeight, {
    Color? color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(13, fontWeight, AppColors.primaryTextColor),
        ),
        AppText(
          text: amount,
          style: appTextStyle(
            13,
            fontWeight,
            color ?? AppColors.primaryTextColor,
          ),
        ),
      ],
    );
  }

  // ==================== Thermal Printing Methods ====================

  Future<void> _printThermalReceipt() async {
    if (_orderData == null) return;

    if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
      _showPrinterNotConnectedDialog();
      return;
    }

    try {
      final template = await _getCustomizedTemplate();
      final receiptData = _convertToReceiptData();

      _showLoadingDialog('Printing receipt...');

      final result = await _thermalPrintService.printReceiptSmart(
        receiptData: receiptData,
        template: template,
      );

      if (mounted) Navigator.of(context).pop();

      if (result.success) {
        NotifySnackBar.show(
          result.message ?? 'Receipt printed successfully',
          SnackBarType.Success,
        );
      } else {
        NotifySnackBar.show(
          result.message ?? 'Print failed',
          SnackBarType.Fail,
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      NotifySnackBar.show('Print error: $e', SnackBarType.Fail);
    }
  }

  void _showPrinterNotConnectedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.whiteColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.print_disabled, color: Colors.orange),
            const SizedBox(width: 10),
            AppText(
              text: 'No Printer Connected',
              style: appTextStyle(18, FontWeight.w600, AppColors.primaryTextColor),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: 'Please connect a thermal printer first.',
              style: appTextStyle(14, FontWeight.w400, AppColors.primaryTextColor),
            ),
            const SizedBox(height: 16),
            AppText(
              text: 'Go to Settings → Printer Configuration to set up your printer.',
              style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: AppText(
              text: 'Cancel',
              style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PrinterConfigurationScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: AppText(
              text: 'Go to Settings',
              style: appTextStyle(14, FontWeight.w600, AppColors.whiteColor),
            ),
          ),
        ],
      ),
    );
  }

  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            CircularProgressIndicator(color: AppColors.primaryBlueColor),
            const SizedBox(width: 20),
            AppText(
              text: message,
              style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
            ),
          ],
        ),
      ),
    );
  }

  Future<ReceiptTemplateModel> _getCustomizedTemplate() async {
    final controller = context.read<ReceiptTemplateController>();
    final settings = await controller.fetchSelectedTemplateSettings(
      context: context,
      showLoader: false,
    );

    final templateId = settings?.templateId;

    ReceiptTemplateModel template;
    switch (templateId) {
      case 'compact_58mm':
        template = ReceiptTemplates.compact58mm;
        break;
      case 'standard_58mm':
        template = ReceiptTemplates.standard58mm;
        break;
      case 'standard_80mm':
        template = ReceiptTemplates.standard80mm;
        break;
      case 'detailed_80mm':
        template = ReceiptTemplates.detailed80mm;
        break;
      case 'retail_80mm_qr':
        template = ReceiptTemplates.retail80mmWithQR;
        break;
      default:
        template = ReceiptTemplates.standard80mm;
    }

    if (settings?.defaultSettings == null) {
      return template;
    }

    final apiSettings = settings!.defaultSettings!;
    final footer = apiSettings.footer;
    final itemColumns = apiSettings.itemColumns;
    final apiHeader = apiSettings.header;

    final updatedItemConfig = template.itemConfig.copyWith(
      showHsn: itemColumns?.showHsn ?? template.itemConfig.showHsn,
      showMrp:
          itemColumns?.showMrp ??
          apiSettings.showMrp ??
          template.itemConfig.showMrp,
      showRate: itemColumns?.showRate ?? template.itemConfig.showRate,
    );

    return template.copyWith(
      showLogo: apiSettings.showLogo ?? template.showLogo,
      showQrCode: apiSettings.showQrCode ?? template.showQrCode,
      showBarcode: apiSettings.showBarcode ?? template.showBarcode,
      showMrp: apiSettings.showMrp ?? template.showMrp,
      showSavings: apiSettings.showSavings ?? template.showSavings,
      showTaxBreakdown: apiSettings.showTaxBreakdown ?? template.showTaxBreakdown,
      showAmountInWords: apiSettings.showAmountInWords ?? template.showAmountInWords,
      showCashReceived: apiSettings.showCashReceived ?? template.showCashReceived,
      showBalanceGiven: apiSettings.showBalanceGiven ?? template.showBalanceGiven,
      header: template.header.copyWith(
        showStoreName: apiHeader?.showStoreName ?? template.header.showStoreName,
        showStoreAddress: apiHeader?.showStoreAddress ?? template.header.showStoreAddress,
        showStorePhone: apiHeader?.showStorePhone ?? template.header.showStorePhone,
        showGstNumber: apiHeader?.showGstNumber ?? template.header.showGstNumber,
        showCustomerName: apiHeader?.showCustomerName ?? template.header.showCustomerName,
      ),
      itemConfig: updatedItemConfig,
      footer: template.footer.copyWith(
        showThankYouMessage: footer?.showThankYouMessage ?? template.footer.showThankYouMessage,
        thankYouMessage: footer?.thankYouMessage ?? template.footer.thankYouMessage,
        showReturnPolicy: footer?.showReturnPolicy ?? template.footer.showReturnPolicy,
        returnPolicyText: footer?.returnPolicyText ?? template.footer.returnPolicyText,
        customMessage: footer?.customMessage,
      ),
    );
  }

  ReceiptData _convertToReceiptData() {
    final order = _orderData!;
    final items = (order['purchaseOrderItems'] as List<dynamic>?) ?? [];
    final orderNumber = order['orderNumber'] ?? 'N/A';
    final vendorName = order['vendorName'];
    final subtotal = ((order['subTotal'] ?? 0) as num).toDouble();
    final tax = ((order['taxAmount'] ?? 0) as num).toDouble();
    final total = ((order['grandTotal'] ?? 0) as num).toDouble();
    final taxType = order['taxType'];
    final cgstAmount = ((order['cgstAmount'] ?? 0) as num).toDouble();
    final sgstAmount = ((order['sgstAmount'] ?? 0) as num).toDouble();
    final igstAmount = ((order['igstAmount'] ?? 0) as num).toDouble();
    final discountAmount = ((order['discountAmount'] ?? 0) as num).toDouble();
    final grossTotal = subtotal + discountAmount;

    final receiptItems = items.map((item) {
      final map = item as Map<String, dynamic>;
      final rate = ((map['rate'] ?? 0) as num).toDouble();
      final qty = ((map['quantity'] ?? 0) as num).toDouble();
      final lineTotal = ((map['lineTotal'] ?? 0) as num).toDouble();

      return ReceiptItemData(
        name: map['variantName'] != null
            ? '${map['itemName'] ?? 'Unknown Item'}-${map['variantName']}'
            : map['itemName'] ?? 'Unknown Item',
        itemCode: map['itemCode']?.toString(),
        quantity: qty,
        mrp: ((map['mrp'] ?? rate) as num).toDouble(),
        rate: rate,
        amount: lineTotal,
        discountPercent: ((map['discountPercent'] ?? 0) as num).toDouble(),
        discountAmount: ((map['discountAmount'] ?? 0) as num).toDouble(),
        taxPercent: ((map['taxPercent'] ?? 0) as num).toDouble(),
        taxAmount: ((map['taxAmount'] ?? 0) as num).toDouble(),
        savings: 0.0,
      );
    }).toList();

    DateTime orderDate;
    try {
      orderDate = DateTime.parse(order['orderDate'].toString());
    } catch (_) {
      orderDate = DateTime.now();
    }

    // Build full address from store details (address, city, state)
    String? fullAddress;
    if (_storeDetails != null) {
      final parts = <String>[];
      if (_storeDetails!.address != null && _storeDetails!.address!.isNotEmpty) parts.add(_storeDetails!.address!);
      if (_storeDetails!.city != null && _storeDetails!.city!.isNotEmpty) parts.add(_storeDetails!.city!);
      if (_storeDetails!.state != null && _storeDetails!.state!.isNotEmpty) parts.add(_storeDetails!.state!);
      if (parts.isNotEmpty) fullAddress = parts.join(', ');
    }

    return ReceiptData(
      storeName: _storeDetails?.storeName ?? 'Store',
      storeAddress: fullAddress,
      storePhone: _storeDetails?.phone,
      storeEmail: _storeDetails?.email,
      gstNumber: _storeDetails?.gstin,
      logoPath: _storeDetails?.logo,
      invoiceNumber: orderNumber,
      invoiceDate: orderDate,
      customerName: vendorName,
      branchName: order['branchName']?.toString(),
      items: receiptItems,
      subtotal: subtotal,
      totalMrp: grossTotal,
      totalSavings: 0.0,
      discountAmount: discountAmount,
      taxAmount: tax,
      total: total,
      taxType: taxType?.toString(),
      cgstAmount: cgstAmount,
      sgstAmount: sgstAmount,
      igstAmount: igstAmount,
      paymentMethod: 'N/A',
      customMessage: 'Purchase Order - ${order['orderNumber']}',
    );
  }
}