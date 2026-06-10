import 'dart:convert';

import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/database/app_database.dart' as db;
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/controller/purchase_entry_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/GetPurchaseEntryInvoice_model.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetBranchDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/views/tools_screens/printer_configuration_screen/ui/printer_configuration_screen.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

class Purchasesuccessscreen extends StatefulWidget {
  final int purchaseId;

  const Purchasesuccessscreen({super.key, required this.purchaseId});

  @override
  State<Purchasesuccessscreen> createState() => _PurchasesuccessscreenState();
}

class _PurchasesuccessscreenState extends State<Purchasesuccessscreen> {
  GetPurchaseEntryInvoice? _invoiceData;
  GetStoreDetails? _storeDetails;
  Branch? _branchDetails;
  bool _isLoading = true;
  final ThermalPrintService _thermalPrintService = ThermalPrintService();

  @override
  void initState() {
    super.initState();
    _thermalPrintService.init();
    // Delay API call to avoid setState during build phase
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchInvoiceData();
      _fetchStoreDetails();
    });
  }

  Future<void> _fetchStoreDetails() async {
    if (OfflineManager.isOffline) {
      // Fallback: load store details from local DB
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
    final controller = Provider.of<CompanySettingsController>(
      context,
      listen: false,
    );
    
    // Check if store details already loaded
    if (controller.getStoreDetails.isNotEmpty) {
      if (mounted) {
        setState(() {
          _storeDetails = controller.getStoreDetails.first;
        });
      }
      return;
    }
    
    // Fetch store details using stored storeId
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
        // Fallback to list endpoint
        final response = await apiProvider.get("/api/StoreSetup", requiresAuth: true);
        final jsonString = jsonEncode(response);
        final storeList = getStoreDetailsFromJson(jsonString);
        if (mounted && storeList.isNotEmpty) {
          setState(() {
            _storeDetails = storeList.first;
          });
        }
      }
    } catch (e) {
      // Silent fail - will use default values
    }
  }

  Future<void> _fetchInvoiceData() async {
    final controller = Provider.of<PurchaseEntryController>(
      context,
      listen: false,
    );
    await controller.fetchPurchaseEntryInvoiceByparchaseId(
      context: context,
      id: widget.purchaseId,
    );

    if (mounted) {
      setState(() {
        if (controller.getAllPurchaseEntryInvoice.isNotEmpty) {
          _invoiceData = controller.getAllPurchaseEntryInvoice.first;
        }
        _isLoading = false;
      });
      
      // Fetch branch details after invoice is loaded
      if (_invoiceData?.branchId != null) {
        _fetchBranchDetails(_invoiceData!.branchId!);
      }
    }
  }

  Future<void> _fetchBranchDetails(int branchId) async {
    if (OfflineManager.isOffline) return;
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Branch", requiresAuth: true);
      final jsonString = jsonEncode(response);
      final branchData = getBranchDetailsFromJson(jsonString);
      
      if (mounted && branchData.branches != null) {
        // Find the branch matching the invoice's branchId
        final branch = branchData.branches!.firstWhere(
          (b) => b.id == branchId,
          orElse: () => branchData.branches!.first,
        );
        setState(() {
          _branchDetails = branch;
        });
      }
    } catch (e) {
      // Silent fail - will use store address
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return WillPopScope(
      onWillPop: () async {
        Navigator.popUntil(context, (route) => route.isFirst);
        return false;
      },
      child: Scaffold(
        appBar: CustomAppBar(
          title: 'Purchase Invoice Summary',
          showBackButton: false,
          centerTitle: true,
        ),
        body: _isLoading
            ? SizedBox.shrink()
            : _invoiceData == null
            ? _buildErrorState(width, height)
            : _buildInvoiceContent(width, height),
      ),
    );
  }

  Widget _buildErrorState(double width, double height) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red),
          SizedBox(height: height * 0.02),
          AppText(
            text: 'Failed to load invoice data',
            style: appTextStyle(
              16,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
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

  Widget _buildInvoiceContent(double width, double height) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.05,
          vertical: height * 0.02,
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
                      text: 'Purchase Invoice',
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
                      text: _invoiceData!.invoiceNumber ?? 'N/A',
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

                  // Invoice Details
                  _buildDetailRow(
                    'Invoice Date',
                    _invoiceData!.invoiceDate != null
                        ? DateFormat(
                            'dd-MM-yyyy',
                          ).format(_invoiceData!.invoiceDate!)
                        : 'N/A',
                  ),
                  SizedBox(height: height * 0.01),
                  _buildDetailRow('Vendor', _invoiceData!.vendorName ?? 'N/A'),
                  SizedBox(height: height * 0.01),
                  _buildDetailRow('Branch', _invoiceData!.branchName ?? 'N/A'),
                  SizedBox(height: height * 0.01),
                  _buildDetailRow(
                    'Payment Method',
                    _invoiceData!.paymentType ?? 'N/A',
                  ),
                  SizedBox(height: height * 0.01),
                  _buildDetailRow(
                    'Tax Type',
                    _invoiceData!.taxType ?? 'N/A',
                  ),

                  SizedBox(height: height * 0.02),
                  Divider(color: AppColors.lightGrey, thickness: 1),
                  SizedBox(height: height * 0.02),

                  // Items Section
                  AppText(
                    text: 'Purchase Items',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.015),

                  if (_invoiceData!.purchaseItems != null &&
                      _invoiceData!.purchaseItems!.isNotEmpty)
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _invoiceData!.purchaseItems!.length,
                      itemBuilder: (context, index) {
                        final item = _invoiceData!.purchaseItems![index];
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
                    '₹${((_invoiceData!.subTotal ?? 0) + (_invoiceData!.discountAmount ?? 0)).toStringAsFixed(2)}',
                    FontWeight.w500,
                  ),
                  SizedBox(height: height * 0.01),
                  _buildAmountRow(
                    'Taxable Amount',
                    '₹${_invoiceData!.subTotal?.toStringAsFixed(2) ?? '0.00'}',
                    FontWeight.w500,
                  ),
                  SizedBox(height: height * 0.01),
                  _buildAmountRow(
                    'Discount',
                    '-₹${_invoiceData!.discountAmount?.toStringAsFixed(2) ?? '0.00'}',
                    FontWeight.w500,
                    color: Colors.red,
                  ),
                  SizedBox(height: height * 0.01),
                  // Show CGST and SGST only when taxType is GST
                  if (_invoiceData!.taxType?.toUpperCase() == 'GST') ...[
                    _buildAmountRow(
                      'CGST',
                      '₹${((_invoiceData!.cgstAmount ?? 0) > 0 ? _invoiceData!.cgstAmount : (_invoiceData!.taxAmount ?? 0) / 2)?.toStringAsFixed(2) ?? '0.00'}',
                      FontWeight.w500,
                    ),
                    SizedBox(height: height * 0.01),
                    _buildAmountRow(
                      'SGST',
                      '₹${((_invoiceData!.sgstAmount ?? 0) > 0 ? _invoiceData!.sgstAmount : (_invoiceData!.taxAmount ?? 0) / 2)?.toStringAsFixed(2) ?? '0.00'}',
                      FontWeight.w500,
                    ),
                  ] else if (_invoiceData!.taxType?.toUpperCase() == 'IGST') ...[
                    // Show IGST only when taxType is IGST
                    _buildAmountRow(
                      'IGST',
                      '₹${((_invoiceData!.igstAmount ?? 0) > 0 ? _invoiceData!.igstAmount : _invoiceData!.taxAmount)?.toStringAsFixed(2) ?? '0.00'}',
                      FontWeight.w500,
                    ),
                  ] else ...[
                    // Fallback: plain tax amount
                    _buildAmountRow(
                      'Tax Amount',
                      '₹${_invoiceData!.taxAmount?.toStringAsFixed(2) ?? '0.00'}',
                      FontWeight.w500,
                    ),
                  ],
                  SizedBox(height: height * 0.015),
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
                          text:
                              '₹${_invoiceData!.grandTotal?.toStringAsFixed(2) ?? '0.00'}',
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

  Widget _buildItemCard(PurchaseItem item, double height) {
    return Padding(
      padding: EdgeInsets.only(bottom: height * 0.015),
      child: Container(
        padding: EdgeInsets.all(height * 0.012),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          border: Border.all(color: AppColors.lightGrey, width: 1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item Name and Quantity
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: AppText(
                    text: item.variantName != null
                        ? '${item.itemName?.capitalizeFirst() ?? 'N/A'}-${item.variantName?.capitalizeFirst()}'
                        : item.itemName ?? 'N/A',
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
                  text: 'Qty: ${item.quantity?.toString() ?? '0'}',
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
                  text: 'Rate: ₹${item.rate?.toStringAsFixed(2) ?? '0'}',
                  style: appTextStyle(
                    11,
                    FontWeight.w500,
                    AppColors.mediumGrey,
                  ),
                ),
                AppText(
                  text: 'Tax: ${item.taxPercent?.toStringAsFixed(1) ?? '0'}%',
                  style: appTextStyle(
                    11,
                    FontWeight.w500,
                    AppColors.mediumGrey,
                  ),
                ),
                AppText(
                  text:
                      'Disc: ${item.discountPercent?.toStringAsFixed(1) ?? '0'}%',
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
                  text: item.purchaseTaxInclusive == true
                      ? 'Tax Inclusive'
                      : 'Tax Exclusive',
                  style: appTextStyle(
                    10,
                    FontWeight.w500,
                    item.purchaseTaxInclusive == true
                        ? Colors.purple
                        : Colors.orange,
                  ),
                ),
                AppText(
                  text: 'Total: ₹${item.lineTotal?.toStringAsFixed(2) ?? '0'}',
                  style: appTextStyle(12, FontWeight.w700, Colors.green[700]!),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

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
    if (_invoiceData == null) return;

    // Check if any printer (Bluetooth or IP) is available
    if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
      _showPrinterNotConnectedDialog();
      return;
    }

    try {
      // Get customized template with saved settings
      final template = await _getCustomizedTemplate();

      // Convert invoice to receipt data
      final receiptData = _convertToReceiptData();

      // Show loading
      _showLoadingDialog('Printing receipt...');

      final result = await _thermalPrintService.printReceiptSmart(
        receiptData: receiptData,
        template: template,
      );

      // Hide loading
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
              text: 'Go to Settings → Printer Configuration ',
              style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
            ),
             AppText(
              text: 'Printer Configuration to set up your printer.',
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
              // Navigate to printer configuration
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
    // Fetch selected template settings from API
    final controller = context.read<ReceiptTemplateController>();
    final settings = await controller.fetchSelectedTemplateSettings(
      context: context,
      showLoader: false,
    );

    // Get template ID from API response
    final templateId = settings?.templateId;

    // Get base template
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

    // If no settings from API, return default template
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

    // Apply customizations from API to template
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
    final items = _invoiceData!.purchaseItems ?? [];
    final invoiceNumber = _invoiceData!.invoiceNumber ?? 'N/A';
    final vendorName = _invoiceData!.vendorName;
    final paymentMethod = _invoiceData!.paymentType ?? 'Cash';
    final subtotal = (_invoiceData!.subTotal ?? 0).toDouble();
    final tax = (_invoiceData!.taxAmount ?? 0).toDouble();
    final total = (_invoiceData!.grandTotal ?? 0).toDouble();
    final taxType = _invoiceData!.taxType;
    final cgstAmount = (_invoiceData!.cgstAmount ?? 0).toDouble();
    final sgstAmount = (_invoiceData!.sgstAmount ?? 0).toDouble();
    final igstAmount = (_invoiceData!.igstAmount ?? 0).toDouble();
    final discountAmount = (_invoiceData!.discountAmount ?? 0).toDouble();

    // Calculate total gross
    final grossTotal = subtotal + discountAmount;

    // Convert items
    final receiptItems = items.map((item) {
      final rate = (item.rate ?? 0).toDouble();
      final qty = (item.quantity ?? 0).toDouble();
      final lineTotal = (item.lineTotal ?? 0).toDouble();

      return ReceiptItemData(
        name: item.variantName != null
            ? '${item.itemName ?? 'Unknown Item'}-${item.variantName}'
            : item.itemName ?? 'Unknown Item',
        itemCode: item.itemCode,
        quantity: qty,
        mrp: (item.mrp ?? rate).toDouble(),
        rate: rate,
        amount: lineTotal,
        discountPercent: (item.discountPercent ?? 0).toDouble(),
        discountAmount: (item.discountAmount ?? 0).toDouble(),
        taxPercent: (item.taxPercent ?? 0).toDouble(),
        taxAmount: (item.taxAmount ?? 0).toDouble(),
        savings: 0.0,
      );
    }).toList();

    // Generate invoice date
    DateTime invoiceDate;
    try {
      invoiceDate = _invoiceData!.invoiceDate ?? DateTime.now();
    } catch (e) {
      invoiceDate = DateTime.now();
    }

    // Build full address from branch details (address, city, state, pincode)
    String? fullAddress;
    if (_branchDetails != null) {
      final parts = <String>[];
      if (_branchDetails!.address != null && _branchDetails!.address!.isNotEmpty) {
        parts.add(_branchDetails!.address!);
      }
      if (_branchDetails!.city != null && _branchDetails!.city!.isNotEmpty) {
        parts.add(_branchDetails!.city!);
      }
      if (_branchDetails!.state != null && _branchDetails!.state!.isNotEmpty) {
        parts.add(_branchDetails!.state!);
      }
      if (_branchDetails!.pincode != null && _branchDetails!.pincode!.isNotEmpty) {
        parts.add(_branchDetails!.pincode!);
      }
      fullAddress = parts.join(', ');
    }

    return ReceiptData(
      storeName: _storeDetails?.storeName ?? 'Store',
      storeAddress: fullAddress,
      storePhone: _storeDetails?.phone,
      storeEmail: _storeDetails?.email,
      gstNumber: _storeDetails?.gstin,
      logoPath: _storeDetails?.logo,
      invoiceNumber: invoiceNumber,
      invoiceDate: invoiceDate,
      customerName: vendorName,
      branchName: _invoiceData!.branchName,
      items: receiptItems,
      subtotal: subtotal,
      totalMrp: grossTotal,
      totalSavings: 0.0,
      discountAmount: discountAmount,
      taxAmount: tax,
      total: total,
      taxType: taxType,
      cgstAmount: cgstAmount,
      sgstAmount: sgstAmount,
      igstAmount: igstAmount,
      paymentMethod: paymentMethod,
      customMessage: 'Purchase Invoice - ${_invoiceData!.invoiceNumber}',
    );
  }
}
