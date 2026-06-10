import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_data_model.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/add_pos_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_invoice_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/sale_invoice_screen.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/pos_sales_screen.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/widgets/pos_cart_items_widget.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/helper/receipt_data_helper.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../utils/app_colors.dart';
import '../../../utils/app_text.dart';
import '../../../utils/app_text_styles.dart';
import '../../../widgets/custom_app_bar.dart';

class GeneratePosSaleScreen extends StatefulWidget {
  final int? customerId;
  final bool isWalkIn;
  final int? branchId;
  final bool isFromHeldCart;
  final int? heldCartId;

  const GeneratePosSaleScreen({
    super.key,
    this.customerId,
    this.isWalkIn = false,
    this.branchId,
    this.isFromHeldCart = false,
    this.heldCartId,
  });

  @override
  State<GeneratePosSaleScreen> createState() => _GeneratePosSaleScreenState();
}

class _GeneratePosSaleScreenState extends State<GeneratePosSaleScreen> {
  final TextEditingController _cashReceivedController = TextEditingController();
  final TextEditingController _invoiceDiscountController =
      TextEditingController();
  final ThermalPrintService _thermalPrintService = ThermalPrintService();

  @override
  void initState() {
    super.initState();
    _thermalPrintService.init();

    // Initialize billing state in controller
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final posSaleController = Provider.of<PosSaleController>(
        context,
        listen: false,
      );

      // Initialize billing state from widget parameters
      posSaleController.initBillingState(
        customerId: widget.customerId,
        isWalkIn: widget.isWalkIn,
        branchId: widget.branchId,
      );

      // Fetch permissions
      posSaleController.fetchPermissions(context: context);

      // Fetch payment services and set default payment method
      final paymentServicesController = Provider.of<PaymentServicesController>(
        context,
        listen: false,
      );
      paymentServicesController
          .fetchPaymentServices(
            context: context,
            branchId: posSaleController.branchId,
          )
          .then((_) {
            _setDefaultPaymentMethod(
              paymentServicesController,
              posSaleController,
            );
          });

      // Fetch general settings for cash received/balance visibility
      final generalSettingsController = Provider.of<GeneralSettingsController>(
        context,
        listen: false,
      );
      generalSettingsController.fetchGeneralSettings(context: context);
    });
  }

  void _setDefaultPaymentMethod(
    PaymentServicesController paymentController,
    PosSaleController posSaleController,
  ) {
    // Set default payment method to first available enabled method
    if (paymentController.cash) {
      posSaleController.setSelectedPaymentMethod("Cash");
    } else if (paymentController.card) {
      posSaleController.setSelectedPaymentMethod("Card");
    } else if (paymentController.upi) {
      posSaleController.setSelectedPaymentMethod("UPI");
    } else if (paymentController.credit) {
      posSaleController.setSelectedPaymentMethod("Credit");
    } else if (paymentController.split) {
      posSaleController.setSelectedPaymentMethod("Split Payment");
    }
  }

  @override
  void dispose() {
    _cashReceivedController.dispose();
    _invoiceDiscountController.dispose();
    super.dispose();
  }

  /// Print receipt for offline sale using cart data directly (no API needed)
  Future<void> _printOfflineReceipt({
    required Map<int, CartItem> cartItems,
    required double subtotal,
    required double taxAmount,
    required double total,
    required String paymentMethod,
    required double invoiceDiscountPercent,
    String? billNo,
    double? cashReceived,
    double? balanceGiven,
    bool showCashReceived = false,
    bool showCashBalance = false,
  }) async {
    _showPrintingDialog();

    final posSaleController = Provider.of<PosSaleController>(
      context,
      listen: false,
    );

    try {
      final companyController = Provider.of<CompanySettingsController>(
        context,
        listen: false,
      );
      final templateController = Provider.of<ReceiptTemplateController>(
        context,
        listen: false,
      );

      // Load receipt template settings from local DB
      await templateController.fetchSelectedTemplateSettings(
        context: context,
        showLoader: false,
      );

      // Get store info from local data
      var storeDetails = companyController.getStoreDetails.isNotEmpty
          ? companyController.getStoreDetails.first
          : null;

      // Fallback: load store details from local DB if company controller is empty
      if (storeDetails == null) {
        try {
          final dao = StoreDataDao(AppDatabase.instance);
          final store = await dao.getFirstStore();
          if (store != null) {
            storeDetails = GetStoreDetails(
              id: store.id,
              adminId: store.adminId,
              storeName: store.storeName,
              businessType: store.businessType,
              phone: store.phone,
              email: store.email,
              address: store.address,
              city: store.city,
              state: store.state,
              gstin: store.gstin,
              logo: store.logo,
            );
          }
        } catch (e) {
          log('Error loading store from DB: $e');
        }
      }

      // Get branch info from local DB
      String? branchName;
      String? branchAddress;
      if (posSaleController.branchId != null) {
        final dao = StoreDataDao(AppDatabase.instance);
        final branch = await dao.getBranch(posSaleController.branchId!);
        if (branch != null) {
          branchName = branch.branchName;
          final parts = <String>[];
          if (branch.address != null && branch.address!.isNotEmpty)
            parts.add(branch.address!);
          if (branch.city != null && branch.city!.isNotEmpty)
            parts.add(branch.city!);
          if (branch.state != null && branch.state!.isNotEmpty)
            parts.add(branch.state!);
          if (branch.pincode != null && branch.pincode!.isNotEmpty)
            parts.add(branch.pincode!);
          if (parts.isNotEmpty) branchAddress = parts.join(', ');
        }
      }

      // Build invoice number from bill number or pending count
      final invoiceNumber =
          billNo ?? 'OFF-${DateTime.now().millisecondsSinceEpoch}';

      // Lookup HSN codes from local DB for all cart items
      final itemDao = ItemDao(AppDatabase.instance);
      final hsnMap = <int, String?>{};
      for (final c in cartItems.values) {
        final itemId = c.item.id;
        if (itemId != null && !hsnMap.containsKey(itemId)) {
          try {
            final dbItem = await itemDao.getById(itemId);
            hsnMap[itemId] = dbItem.hsnCode;
          } catch (_) {}
        }
      }

      // Build receipt items from cart
      final receiptItems = cartItems.values.map((c) {
        final mrp = (c.item.mrp ?? c.unitPrice).toDouble();
        final rate = c.unitPrice;
        final qty = c.quantity;
        final savings = (mrp - rate) * qty;

        String itemName = c.item.itemName ?? 'Unknown Item';
        if (c.variantId != null && c.item.variants != null) {
          final variant = c.item.variants!
              .where((v) => v.id == c.variantId)
              .toList();
          if (variant.isNotEmpty && variant.first.name != null) {
            itemName = '$itemName (${variant.first.name})';
          }
        }

        // Collect serial numbers from cart item
        final serialNumbers = c.selectedSerialNumbers.isNotEmpty
            ? c.selectedSerialNumbers
            : null;

        return ReceiptItemData(
          name: itemName,
          hsnCode: hsnMap[c.item.id],
          quantity: qty,
          mrp: mrp,
          rate: rate,
          amount: c.totalPrice,
          discountPercent: c.discount,
          discountAmount: c.discountAmount,
          taxPercent: (c.item.tax ?? 0).toDouble(),
          taxAmount: c.taxAmount,
          savings: savings > 0 ? savings : 0.0,
          serialNumbers: serialNumbers,
        );
      }).toList();

      // Calculate totals
      final totalMrp = cartItems.values.fold(
        0.0,
        (sum, c) => sum + ((c.item.mrp ?? c.unitPrice).toDouble() * c.quantity),
      );
      final totalDiscount = cartItems.values.fold(
        0.0,
        (sum, c) => sum + c.discountAmount,
      );
      final invoiceDiscountAmount =
          (subtotal + taxAmount) * invoiceDiscountPercent / 100;

      // Build split payments if applicable
      List<ReceiptPaymentDetail>? splitPayments;
      if (paymentMethod == 'Split Payment') {
        splitPayments = posSaleController.splitPayments.map((p) {
          return ReceiptPaymentDetail(
            method: p['paymentMethod'] as String,
            amount: (p['amount'] as num).toDouble(),
          );
        }).toList();
      }

      // Resolve logo path for offline
      String? logoPath;
      final logoSource = storeDetails?.logo;
      if (logoSource != null && logoSource.isNotEmpty) {
        logoPath = logoSource.startsWith('http') || logoSource.startsWith('/')
            ? logoSource
            : '${ApiEndpoint.baseUrl}$logoSource';
      }
      // Fallback: try getting logo from local DB if company controller didn't have it
      if (logoPath == null) {
        try {
          final dao = StoreDataDao(AppDatabase.instance);
          final store = await dao.getFirstStore();
          if (store?.logo != null && store!.logo!.isNotEmpty) {
            logoPath =
                store.logo!.startsWith('http') || store.logo!.startsWith('/')
                ? store.logo
                : '${ApiEndpoint.baseUrl}${store.logo}';
          }
        } catch (_) {}
      }

      // Generate barcode and QR code data for offline receipt
      final barcodeData = ReceiptDataHelper.generateBarcodeData(
        storeCode: 'BLX',
        billNo: invoiceNumber,
        date: DateTime.now(),
        total: total,
      );
      final storeName = storeDetails?.storeName ?? 'Store';
      final qrCodeData =
          'upi://pay?pa=store@upi&pn=${Uri.encodeComponent(storeName)}&am=${total.toStringAsFixed(2)}&tn=$invoiceNumber';

      final receiptData = ReceiptData(
        storeName: storeDetails?.storeName,
        storeAddress: branchAddress,
        storePhone: storeDetails?.phone,
        storeEmail: storeDetails?.email,
        gstNumber: storeDetails?.gstin,
        branchName: branchName,
        invoiceNumber: invoiceNumber,
        invoiceDate: DateTime.now(),
        items: receiptItems,
        subtotal: subtotal,
        totalMrp: totalMrp,
        totalSavings: totalMrp - (subtotal + taxAmount),
        discountAmount: totalDiscount,
        invoiceDiscountAmount: invoiceDiscountAmount,
        invoiceDiscountPercent: invoiceDiscountPercent,
        taxAmount: taxAmount,
        total: total,
        taxType: posSaleController.taxType,
        cgstAmount: taxAmount / 2,
        sgstAmount: taxAmount / 2,
        paymentMethod: paymentMethod,
        splitPayments: splitPayments,
        amountReceived: cashReceived,
        changeAmount: balanceGiven,
        logoPath: logoPath,
        barcodeData: barcodeData,
        qrCodeData: qrCodeData,
      );

      // Close printing dialog
      if (mounted) Navigator.of(context).pop();

      // Check printer
      if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
        if (mounted) {
          _showResultSnackBar(
            message: 'Sale saved offline! No printer connected.',
            isSuccess: true,
          );
        }
        posSaleController.clearCart();
        if (mounted) Navigator.pop(context, true);
        return;
      }

      // Get template (defaults to standard80mm offline)
      final template = _getReceiptTemplate(templateController);

      // Print
      final printResult = await _thermalPrintService.printReceiptSmart(
        receiptData: receiptData,
        template: template,
      );

      if (mounted) {
        if (printResult.success) {
          _showResultSnackBar(
            message: 'Sale saved & printed successfully!',
            isSuccess: true,
          );
        } else {
          _showResultSnackBar(
            message:
                'Sale saved! Print failed: ${printResult.message ?? "Unknown error"}',
            isSuccess: false,
          );
        }
      }

      posSaleController.clearCart();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      log('Error in offline print: $e');
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        _showResultSnackBar(
          message: 'Sale saved offline! Print error occurred.',
          isSuccess: false,
        );
      }
      posSaleController.clearCart();
      if (mounted) Navigator.pop(context, true);
    }
  }

  /// Fetch invoice and print thermal receipt directly (for fast checkout)
  /// Uses same receipt data logic as SaleInvoiceScreen for consistency
  Future<void> _fetchAndPrintReceipt(String billNo) async {
    // Show printing dialog
    _showPrintingDialog();

    try {
      // Get all needed controllers
      final invoiceController = Provider.of<PosInvoiceController>(
        context,
        listen: false,
      );
      final templateController = Provider.of<ReceiptTemplateController>(
        context,
        listen: false,
      );
      final companyController = Provider.of<CompanySettingsController>(
        context,
        listen: false,
      );
      final generalSettingsController = Provider.of<GeneralSettingsController>(
        context,
        listen: false,
      );

      // Fetch invoice, template settings, and general settings in parallel
      final invoiceFuture = invoiceController.getInvoiceDetails(
        context: context,
        invoiceId: billNo,
        showLoader: false,
      );
      final templateFuture = templateController.fetchSelectedTemplateSettings(
        context: context,
        showLoader: false,
      );

      // Wait for all to complete
      final invoice = await invoiceFuture;
      await templateFuture;

      // Close printing dialog
      if (mounted) Navigator.of(context).pop();

      if (invoice == null) {
        _showResultSnackBar(
          message: 'Bill #$billNo created! Could not fetch for printing.',
          isSuccess: true,
        );
        if (mounted) Navigator.pop(context, true);
        return;
      }

      // Check if thermal printer is available
      if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
        _showResultSnackBar(
          message: 'Bill #$billNo created! No printer connected.',
          isSuccess: true,
        );
        if (mounted) Navigator.pop(context, true);
        return;
      }

      // Get general settings for cash received/balance visibility
      bool showCashReceived = false;
      bool showCashBalance = false;
      if (generalSettingsController.getGeneralSettings.isNotEmpty) {
        final branchId = invoice.branchId;
        final settings = generalSettingsController.getGeneralSettings
            .firstWhere(
              (s) => s.branchId == branchId,
              orElse: () => generalSettingsController.getGeneralSettings.first,
            );
        showCashReceived = settings.showCashReceived ?? false;
        showCashBalance = settings.showCashBalance ?? false;
      }

      // Get store details - prefer from invoice response, fallback to company controller
      final invoiceStore = invoice.storeDetails;
      final storeDetails = companyController.getStoreDetails.isNotEmpty
          ? companyController.getStoreDetails.first
          : null;

      String? logoPath;
      final logoSource =
          invoiceStore?.logo ?? invoice.logoPath ?? storeDetails?.logo;
      if (logoSource != null && logoSource.isNotEmpty) {
        logoPath = logoSource.startsWith('http') || logoSource.startsWith('/')
            ? logoSource
            : '${ApiEndpoint.baseUrl}$logoSource';
      }

      // Build branch address if available
      String? branchAddress;
      try {
        if (invoice.branchId != null) {
          if (OfflineManager.isOffline) {
            final dao = StoreDataDao(AppDatabase.instance);
            final localBranch = await dao.getBranch(invoice.branchId!);
            if (localBranch != null) {
              final parts = <String>[];
              if (localBranch.address != null &&
                  localBranch.address!.isNotEmpty)
                parts.add(localBranch.address!);
              if (localBranch.city != null && localBranch.city!.isNotEmpty)
                parts.add(localBranch.city!);
              if (localBranch.state != null && localBranch.state!.isNotEmpty)
                parts.add(localBranch.state!);
              if (localBranch.pincode != null &&
                  localBranch.pincode!.isNotEmpty)
                parts.add(localBranch.pincode!);
              if (parts.isNotEmpty) branchAddress = parts.join(', ');
            }
          } else {
            final apiProvider = ApiProvider();
            final branchResponse = await apiProvider.get(
              "/api/Branch",
              requiresAuth: true,
            );
            if (branchResponse != null && branchResponse is List) {
              final branchMap = branchResponse.firstWhere(
                (b) => b['id'] == invoice.branchId,
                orElse: () => null,
              );
              if (branchMap != null) {
                final parts = <String>[];
                if (branchMap['address'] != null &&
                    branchMap['address'].toString().isNotEmpty) {
                  parts.add(branchMap['address'].toString());
                }
                if (branchMap['city'] != null &&
                    branchMap['city'].toString().isNotEmpty) {
                  parts.add(branchMap['city'].toString());
                }
                if (branchMap['state'] != null &&
                    branchMap['state'].toString().isNotEmpty) {
                  parts.add(branchMap['state'].toString());
                }
                if (branchMap['pincode'] != null &&
                    branchMap['pincode'].toString().isNotEmpty) {
                  parts.add(branchMap['pincode'].toString());
                }
                if (parts.isNotEmpty) {
                  branchAddress = parts.join(', ');
                }
              }
            }
          }
        }
      } catch (e) {
        log('Error fetching branch details for receipt: $e');
      }

      // Convert invoice to receipt data using helper (same logic as SaleInvoiceScreen)
      final receiptData = ReceiptDataHelper.fromInvoice(
        invoice: invoice,
        storeName: invoiceStore?.storeName ?? storeDetails?.storeName,
        storeAddress: branchAddress,
        storePhone: invoiceStore?.phone ?? storeDetails?.phone,
        storeEmail: invoiceStore?.email ?? storeDetails?.email,
        gstNumber: invoiceStore?.gstin ?? storeDetails?.gstin,
        logoPath: logoPath,
        showCashReceived: showCashReceived,
        showCashBalance: showCashBalance,
      );

      // Get template
      final template = _getReceiptTemplate(templateController);

      // Print receipt
      final printResult = await _thermalPrintService.printReceiptSmart(
        receiptData: receiptData,
        template: template,
      );

      if (printResult.success) {
        _showResultSnackBar(
          message: 'Bill #$billNo printed successfully!',
          isSuccess: true,
        );
      } else {
        _showResultSnackBar(
          message:
              'Bill created! Print failed: ${printResult.message ?? "Unknown error"}',
          isSuccess: false,
        );
      }

      // Navigate back
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      log('Error in direct print: $e');
      // Close dialog if still open
      if (mounted) Navigator.of(context).pop();

      _showResultSnackBar(
        message: 'Bill created! Print error occurred.',
        isSuccess: false,
      );
      if (mounted) Navigator.pop(context, true);
    }
  }

  /// Get receipt template based on saved settings
  ReceiptTemplateModel _getReceiptTemplate(
    ReceiptTemplateController controller,
  ) {
    final settings = controller.selectedTemplateSettings;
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

    // Apply customizations if available
    if (settings?.defaultSettings != null) {
      final apiSettings = settings!.defaultSettings!;
      final footer = apiSettings.footer;
      final itemColumns = apiSettings.itemColumns;

      final updatedItemConfig = template.itemConfig.copyWith(
        showHsn: itemColumns?.showHsn ?? template.itemConfig.showHsn,
        showMrp:
            itemColumns?.showMrp ??
            apiSettings.showMrp ??
            template.itemConfig.showMrp,
        showRate: itemColumns?.showRate ?? template.itemConfig.showRate,
      );

      final apiHeader = apiSettings.header;

      template = template.copyWith(
        showLogo: apiSettings.showLogo ?? template.showLogo,
        showQrCode: apiSettings.showQrCode ?? template.showQrCode,
        showBarcode: apiSettings.showBarcode ?? template.showBarcode,
        showMrp: apiSettings.showMrp ?? template.showMrp,
        showSavings: apiSettings.showSavings ?? template.showSavings,
        showTaxBreakdown:
            apiSettings.showTaxBreakdown ?? template.showTaxBreakdown,
        showAmountInWords:
            apiSettings.showAmountInWords ?? template.showAmountInWords,
        showCashReceived:
            apiSettings.showCashReceived ?? template.showCashReceived,
        showBalanceGiven:
            apiSettings.showBalanceGiven ?? template.showBalanceGiven,
        header: template.header.copyWith(
          showStoreName:
              apiHeader?.showStoreName ?? template.header.showStoreName,
          showStoreAddress:
              apiHeader?.showStoreAddress ?? template.header.showStoreAddress,
          showStorePhone:
              apiHeader?.showStorePhone ?? template.header.showStorePhone,
          showGstNumber:
              apiHeader?.showGstNumber ?? template.header.showGstNumber,
          showCustomerName:
              apiHeader?.showCustomerName ?? template.header.showCustomerName,
        ),
        itemConfig: updatedItemConfig,
        footer: template.footer.copyWith(
          showThankYouMessage:
              footer?.showThankYouMessage ??
              template.footer.showThankYouMessage,
          thankYouMessage:
              footer?.thankYouMessage ?? template.footer.thankYouMessage,
          showReturnPolicy:
              footer?.showReturnPolicy ?? template.footer.showReturnPolicy,
          returnPolicyText:
              footer?.returnPolicyText ?? template.footer.returnPolicyText,
          customMessage: footer?.customMessage,
        ),
      );
    }

    return template;
  }

  void _showInsufficientStockDialog(
    BuildContext ctx,
    List<Map<String, dynamic>> items,
  ) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
            const SizedBox(width: 8),
            Text(
              'Insufficient Stock',
              style: appTextStyle(
                16,
                FontWeight.w700,
                AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: items.map((item) {
              final available = (item['available'] as double);
              final required_ = (item['required'] as double);
              final availStr = available % 1 == 0
                  ? '${available.toInt()}'
                  : available.toStringAsFixed(1);
              final reqStr = required_ % 1 == 0
                  ? '${required_.toInt()}'
                  : required_.toStringAsFixed(1);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Icon(Icons.circle, size: 6, color: Colors.red),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item['name']}',
                            style: appTextStyle(
                              13,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Available: $availStr, Required: $reqStr',
                            style: appTextStyle(
                              12,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              'OK',
              style: appTextStyle(
                14,
                FontWeight.w600,
                AppColors.primaryBlueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Show printing in progress dialog
  void _showPrintingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.whiteColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.primaryBlueColor),
            const SizedBox(width: 20),
            Expanded(
              child: AppText(
                text: 'Generating receipt...',
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Show result snackbar
  void _showResultSnackBar({required String message, required bool isSuccess}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.warning_amber_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: isSuccess ? Colors.green : Colors.orange,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Hold the current sale for later
  Future<void> _onHoldSale() async {
    final posSaleController = Provider.of<PosSaleController>(
      context,
      listen: false,
    );

    // Validate cart is not empty
    if (posSaleController.cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cart is empty. Add items to hold.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    // Show confirm dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.pause_circle_outline_rounded,
              color: AppColors.primaryBlueColor,
              size: 24,
            ),
            SizedBox(width: 10),
            Text(
              'Hold Sale',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to hold this sale? You can resume it later.',
          style: TextStyle(fontSize: 14, color: AppColors.mediumGrey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: AppColors.hintTextColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Confirm Hold',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final addPosSaleController = Provider.of<AddPosSaleController>(
      context,
      listen: false,
    );

    bool success;

    if (widget.heldCartId != null) {
      // Update existing held cart via PUT
      success = await addPosSaleController.updateHeldSale(
        context: context,
        heldCartId: widget.heldCartId!,
        customerId: posSaleController.isWalkIn
            ? null
            : posSaleController.customerId,
        branchId: posSaleController.branchId,
        cartItems: posSaleController.cart,
        paymentMethod: posSaleController.selectedPaymentMethod,
      );
    } else {
      // Create new held cart via POST
      success = await addPosSaleController.holdSale(
        context: context,
        customerId: posSaleController.isWalkIn
            ? null
            : posSaleController.customerId,
        branchId: posSaleController.branchId,
        cartItems: posSaleController.cart,
        paymentMethod: posSaleController.selectedPaymentMethod,
      );
    }

    if (success && mounted) {
      posSaleController.clearCart();
      // Pop with false to indicate held/updated (not a bill generation)
      Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    final isTablet = size.shortestSide > 600;
    final isLandscape = width > height;

    return Consumer<PosSaleController>(
      builder: (context, controller, child) {
        // Calculate totals
        final subtotal =
            controller.subtotalAmount; // Taxable amount after discount
        final taxAmount = controller.totalTax;
        final total = controller.totalAmount;
        final discount = controller.totalDiscount;

        return Scaffold(
          appBar: CustomAppBar(title: "Bill Summary", centerTitle: true),
          bottomNavigationBar: itemTotalButton(
            subtotal,
            taxAmount,
            total,
            discount,
          ),
          body: controller.cart.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 64,
                        color: Colors.grey.shade300,
                      ),
                      SizedBox(height: 16),
                      AppText(
                        text: "No items in cart",
                        style: appTextStyle(
                          16,
                          FontWeight.w500,
                          AppColors.hintTextColor,
                        ),
                      ),
                    ],
                  ),
                )
              : isTablet && isLandscape
              ? _buildTabletBody(
                  controller,
                  isTablet,
                  isLandscape,
                  width,
                  height,
                  subtotal,
                  taxAmount,
                  total,
                  discount,
                )
              : SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: isTablet ? 20 : height * 0.015,
                      horizontal: isTablet ? 24 : width * 0.03,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cart Items Section
                        Consumer<GeneralSettingsController>(
                          builder: (context, generalSettingsController, child) {
                            final branchNegativeStockEntry =
                                generalSettingsController
                                    .getGeneralSettings
                                    .isNotEmpty
                                ? (generalSettingsController
                                          .getGeneralSettings
                                          .first
                                          .negativeStockEntry ??
                                      false)
                                : false;
                            return PosCartItemsWidget(
                              cartItems: controller.cart,
                              canUpdatePrice: controller.canUpdatePriceInBill(),
                              canManageDiscount: controller.canManageDiscount(),
                              branchId: controller.branchId,
                              initialCustomerId: controller.customerId,
                              branchNegativeStockEntry:
                                  branchNegativeStockEntry,
                              onCustomerChanged: (customerId, isWalkIn) {
                                controller.setCustomerInfo(
                                  customerId,
                                  isWalkIn,
                                );
                              },
                              onAddMoreItems: widget.isFromHeldCart
                                  ? () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const PosSalesScreen(
                                                isFromEdit: true,
                                              ),
                                        ),
                                      ).then((_) {
                                        if (mounted) {
                                          setState(() {});
                                        }
                                      });
                                    }
                                  : null,
                            );
                          },
                        ),

                        SizedBox(height: height * 0.02),

                        // Tax Type Section - Inline Toggle Style
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.receipt_long_rounded,
                                size: 20,
                                color: AppColors.primaryBlueColor,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Tax:',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryTextColor,
                                ),
                              ),
                              SizedBox(width: 12),
                              // Toggle Container
                              Container(
                                padding: EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(25),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: () => controller.setTaxType('GST'),
                                      child: AnimatedContainer(
                                        duration: Duration(milliseconds: 200),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: controller.taxType == 'GST'
                                              ? AppColors.primaryBlueColor
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            22,
                                          ),
                                          boxShadow: controller.taxType == 'GST'
                                              ? [
                                                  BoxShadow(
                                                    color: AppColors
                                                        .primaryBlueColor
                                                        .withOpacity(0.3),
                                                    blurRadius: 4,
                                                    offset: Offset(0, 2),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Text(
                                          'GST',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: controller.taxType == 'GST'
                                                ? Colors.white
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () =>
                                          controller.setTaxType('IGST'),
                                      child: AnimatedContainer(
                                        duration: Duration(milliseconds: 200),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: controller.taxType == 'IGST'
                                              ? AppColors.primaryBlueColor
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            22,
                                          ),
                                          boxShadow:
                                              controller.taxType == 'IGST'
                                              ? [
                                                  BoxShadow(
                                                    color: AppColors
                                                        .primaryBlueColor
                                                        .withOpacity(0.3),
                                                    blurRadius: 4,
                                                    offset: Offset(0, 2),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Text(
                                          'IGST',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: controller.taxType == 'IGST'
                                                ? Colors.white
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: isTablet ? 20 : height * 0.02),

                        // Invoice Discount Section (only if user has permission)
                        if (controller.canApplyInvoiceDiscount())
                          _buildInvoiceDiscountSection(
                            controller,
                            isTablet,
                            width,
                            height,
                            _invoiceDiscountController,
                          ),

                        if (controller.canApplyInvoiceDiscount())
                          SizedBox(height: isTablet ? 20 : height * 0.02),

                        // Payment Methods Section
                        Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 10,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Consumer<PaymentServicesController>(
                                builder: (context, paymentController, child) {
                                  final paymentMethod =
                                      controller.selectedPaymentMethod;
                                  return Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.green.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.payment_rounded,
                                          size: 18,
                                          color: Colors.green.shade600,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      AppText(
                                        text: 'Payment Method',
                                        style: appTextStyle(
                                          15,
                                          FontWeight.w600,
                                          AppColors.primaryTextColor,
                                        ),
                                      ),
                                      Spacer(),
                                      if (paymentMethod == 'UPI')
                                        GestureDetector(
                                          onTap: () => _showUpiQrDialog(
                                            context,
                                            total,
                                            paymentController,
                                          ),
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryBlueColor
                                                  .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: AppColors
                                                    .primaryBlueColor
                                                    .withOpacity(0.3),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.qr_code_rounded,
                                                  size: 16,
                                                  color: AppColors
                                                      .primaryBlueColor,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Show QR',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors
                                                        .primaryBlueColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              SizedBox(height: 14),
                              Consumer<PaymentServicesController>(
                                builder: (context, paymentController, child) {
                                  final paymentMethod =
                                      controller.selectedPaymentMethod;
                                  return Column(
                                    children: [
                                      // Payment Method Grid - Only show enabled methods
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        children: [
                                          if (paymentController.cash)
                                            _buildPaymentChip(
                                              title: "Cash",
                                              icon: Icons.money_rounded,
                                              isSelected:
                                                  paymentMethod == "Cash",
                                              onTap: () => controller
                                                  .setSelectedPaymentMethod(
                                                    "Cash",
                                                  ),
                                            ),
                                          if (paymentController.card)
                                            _buildPaymentChip(
                                              title: "Card",
                                              icon: Icons.credit_card_rounded,
                                              isSelected:
                                                  paymentMethod == "Card",
                                              onTap: () => controller
                                                  .setSelectedPaymentMethod(
                                                    "Card",
                                                  ),
                                            ),
                                          if (paymentController.upi)
                                            _buildPaymentChip(
                                              title: "UPI",
                                              icon: Icons.qr_code_rounded,
                                              isSelected:
                                                  paymentMethod == "UPI",
                                              onTap: () => controller
                                                  .setSelectedPaymentMethod(
                                                    "UPI",
                                                  ),
                                            ),
                                          if (paymentController.credit)
                                            _buildPaymentChip(
                                              title: "Credit",
                                              icon: Icons
                                                  .account_balance_wallet_rounded,
                                              isSelected:
                                                  paymentMethod == "Credit",
                                              onTap: () => controller
                                                  .setSelectedPaymentMethod(
                                                    "Credit",
                                                  ),
                                            ),
                                          if (paymentController.split)
                                            _buildPaymentChip(
                                              title: "Split",
                                              icon: Icons.call_split_rounded,
                                              isSelected:
                                                  paymentMethod ==
                                                  "Split Payment",
                                              onTap: () {
                                                controller
                                                    .setSelectedPaymentMethod(
                                                      "Split Payment",
                                                    );
                                                _showSplitPaymentDialog(
                                                  total,
                                                  controller,
                                                );
                                              },
                                            ),
                                        ],
                                      ),

                                      // Show cash received input when Cash is selected and settings allow it
                                      if (paymentMethod == "Cash") ...[
                                        Consumer<GeneralSettingsController>(
                                          builder:
                                              (
                                                context,
                                                generalSettingsController,
                                                child,
                                              ) {
                                                // Find settings for current branch or use first one
                                                final branchId =
                                                    controller.branchId;
                                                final settings =
                                                    generalSettingsController
                                                        .getGeneralSettings
                                                        .isNotEmpty
                                                    ? generalSettingsController
                                                          .getGeneralSettings
                                                          .firstWhere(
                                                            (s) =>
                                                                s.branchId ==
                                                                branchId,
                                                            orElse: () =>
                                                                generalSettingsController
                                                                    .getGeneralSettings
                                                                    .first,
                                                          )
                                                    : null;

                                                final showCashReceived =
                                                    settings
                                                        ?.showCashReceived ??
                                                    false;
                                                final showCashBalance =
                                                    settings?.showCashBalance ??
                                                    false;

                                                if (showCashReceived ||
                                                    showCashBalance) {
                                                  return Column(
                                                    children: [
                                                      SizedBox(height: 16),
                                                      _buildCashReceivedSection(
                                                        total,
                                                        isTablet,
                                                        width,
                                                        height,
                                                        controller,
                                                        showCashReceived:
                                                            showCashReceived,
                                                        showCashBalance:
                                                            showCashBalance,
                                                      ),
                                                    ],
                                                  );
                                                }
                                                return SizedBox.shrink();
                                              },
                                        ),
                                      ],

                                      // Show customer credit info when Credit is selected
                                      if (paymentMethod == "Credit") ...[
                                        SizedBox(height: 16),
                                        Consumer<CustomerController>(
                                          builder: (context, customerController, child) {
                                            final selectedId =
                                                controller.customerId;
                                            if (selectedId == null ||
                                                controller.isWalkIn) {
                                              return Container(
                                                padding: EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: Colors.orange.shade50,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color:
                                                        Colors.orange.shade200,
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .warning_amber_rounded,
                                                      color: Colors
                                                          .orange
                                                          .shade700,
                                                      size: 20,
                                                    ),
                                                    SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        'Please select a customer for credit payment',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: Colors
                                                              .orange
                                                              .shade800,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            }
                                            final customer = customerController
                                                .allCustomers
                                                .where(
                                                  (c) => c.id == selectedId,
                                                )
                                                .firstOrNull;
                                            if (customer == null)
                                              return SizedBox.shrink();
                                            final outstanding =
                                                customer.outstandingBalance ??
                                                0;
                                            final creditLimit =
                                                customer.creditLimit ?? 0;
                                            final available =
                                                creditLimit -
                                                outstanding.toDouble();
                                            return Container(
                                              padding: EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.blue.shade50,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: Border.all(
                                                  color: Colors.blue.shade200,
                                                ),
                                              ),
                                              child: Column(
                                                children: [
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(
                                                        'Customer',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: Colors
                                                              .grey
                                                              .shade600,
                                                        ),
                                                      ),
                                                      Text(
                                                        customer.name ?? '',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  SizedBox(height: 6),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(
                                                        'Outstanding',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: Colors
                                                              .grey
                                                              .shade600,
                                                        ),
                                                      ),
                                                      Text(
                                                        '₹${outstanding.toStringAsFixed(2)}',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: outstanding > 0
                                                              ? Colors
                                                                    .red
                                                                    .shade600
                                                              : Colors
                                                                    .green
                                                                    .shade600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  SizedBox(height: 6),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(
                                                        'Credit Limit',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: Colors
                                                              .grey
                                                              .shade600,
                                                        ),
                                                      ),
                                                      Text(
                                                        '₹${creditLimit.toStringAsFixed(2)}',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  if (creditLimit > 0) ...[
                                                    SizedBox(height: 6),
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          'Available Credit',
                                                          style: TextStyle(
                                                            fontSize: 13,
                                                            color: Colors
                                                                .grey
                                                                .shade600,
                                                          ),
                                                        ),
                                                        Text(
                                                          '₹${available.toStringAsFixed(2)}',
                                                          style: TextStyle(
                                                            fontSize: 13,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: available > 0
                                                                ? Colors
                                                                      .green
                                                                      .shade600
                                                                : Colors
                                                                      .red
                                                                      .shade600,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ],

                                      // Show split payment details if selected
                                      if (paymentMethod == "Split Payment" &&
                                          controller
                                              .splitPayments
                                              .isNotEmpty) ...[
                                        SizedBox(height: 16),
                                        _buildSplitPaymentSummary(
                                          total,
                                          height,
                                          controller,
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: height * 0.02),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  /// Tablet two-column layout: cart items on left, settings/payment on right
  Widget _buildTabletBody(
    PosSaleController controller,
    bool isTablet,
    bool isLandscape,
    double width,
    double height,
    double subtotal,
    double taxAmount,
    double total,
    double discount,
  ) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left column: Cart items
          Expanded(
            flex: isLandscape ? 5 : 5,
            child: SingleChildScrollView(
              child: Consumer<GeneralSettingsController>(
                builder: (context, generalSettingsController, child) {
                  final branchNegativeStockEntry =
                      generalSettingsController.getGeneralSettings.isNotEmpty
                      ? (generalSettingsController
                                .getGeneralSettings
                                .first
                                .negativeStockEntry ??
                            false)
                      : false;
                  return PosCartItemsWidget(
                    cartItems: controller.cart,
                    canUpdatePrice: controller.canUpdatePriceInBill(),
                    canManageDiscount: controller.canManageDiscount(),
                    branchId: controller.branchId,
                    initialCustomerId: controller.customerId,
                    branchNegativeStockEntry: branchNegativeStockEntry,
                    onCustomerChanged: (customerId, isWalkIn) {
                      controller.setCustomerInfo(customerId, isWalkIn);
                    },
                    onAddMoreItems: widget.isFromHeldCart
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const PosSalesScreen(isFromEdit: true),
                              ),
                            ).then((_) {
                              if (mounted) setState(() {});
                            });
                          }
                        : null,
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 20),
          // Right column: Tax, Discount, Payment
          Expanded(
            flex: isLandscape ? 4 : 5,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tax Type Toggle
                  _buildTaxTypeSection(controller),
                  const SizedBox(height: 16),
                  // Invoice Discount
                  if (controller.canApplyInvoiceDiscount()) ...[
                    _buildInvoiceDiscountSection(
                      controller,
                      isTablet,
                      width,
                      height,
                      _invoiceDiscountController,
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Payment Methods
                  _buildPaymentSection(
                    controller,
                    total,
                    isTablet,
                    width,
                    height,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tax type toggle widget extracted for reuse in tablet layout
  Widget _buildTaxTypeSection(PosSaleController controller) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 20,
            color: AppColors.primaryBlueColor,
          ),
          const SizedBox(width: 10),
          Text(
            'Tax:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => controller.setTaxType('GST'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: controller.taxType == 'GST'
                          ? AppColors.primaryBlueColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: controller.taxType == 'GST'
                          ? [
                              BoxShadow(
                                color: AppColors.primaryBlueColor.withOpacity(
                                  0.3,
                                ),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      'GST',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: controller.taxType == 'GST'
                            ? Colors.white
                            : Colors.grey.shade600,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => controller.setTaxType('IGST'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: controller.taxType == 'IGST'
                          ? AppColors.primaryBlueColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: controller.taxType == 'IGST'
                          ? [
                              BoxShadow(
                                color: AppColors.primaryBlueColor.withOpacity(
                                  0.3,
                                ),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      'IGST',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: controller.taxType == 'IGST'
                            ? Colors.white
                            : Colors.grey.shade600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Payment section widget extracted for reuse in tablet layout
  Widget _buildPaymentSection(
    PosSaleController controller,
    double total,
    bool isTablet,
    double width,
    double height,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.payment_rounded,
                  size: 18,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(width: 10),
              AppText(
                text: 'Payment Method',
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Consumer<PaymentServicesController>(
            builder: (context, paymentController, child) {
              final paymentMethod = controller.selectedPaymentMethod;
              return Column(
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      if (paymentController.cash)
                        _buildPaymentChip(
                          title: "Cash",
                          icon: Icons.money_rounded,
                          isSelected: paymentMethod == "Cash",
                          onTap: () =>
                              controller.setSelectedPaymentMethod("Cash"),
                        ),
                      if (paymentController.card)
                        _buildPaymentChip(
                          title: "Card",
                          icon: Icons.credit_card_rounded,
                          isSelected: paymentMethod == "Card",
                          onTap: () =>
                              controller.setSelectedPaymentMethod("Card"),
                        ),
                      if (paymentController.upi)
                        _buildPaymentChip(
                          title: "UPI",
                          icon: Icons.qr_code_rounded,
                          isSelected: paymentMethod == "UPI",
                          onTap: () =>
                              controller.setSelectedPaymentMethod("UPI"),
                        ),
                      if (paymentController.credit)
                        _buildPaymentChip(
                          title: "Credit",
                          icon: Icons.account_balance_wallet_rounded,
                          isSelected: paymentMethod == "Credit",
                          onTap: () =>
                              controller.setSelectedPaymentMethod("Credit"),
                        ),
                      if (paymentController.split)
                        _buildPaymentChip(
                          title: "Split",
                          icon: Icons.call_split_rounded,
                          isSelected: paymentMethod == "Split Payment",
                          onTap: () {
                            controller.setSelectedPaymentMethod(
                              "Split Payment",
                            );
                            _showSplitPaymentDialog(total, controller);
                          },
                        ),
                    ],
                  ),
                  if (paymentMethod == "Cash") ...[
                    Consumer<GeneralSettingsController>(
                      builder: (context, generalSettingsController, child) {
                        final branchId = controller.branchId;
                        final settings =
                            generalSettingsController
                                .getGeneralSettings
                                .isNotEmpty
                            ? generalSettingsController.getGeneralSettings
                                  .firstWhere(
                                    (s) => s.branchId == branchId,
                                    orElse: () => generalSettingsController
                                        .getGeneralSettings
                                        .first,
                                  )
                            : null;
                        final showCashReceived =
                            settings?.showCashReceived ?? false;
                        final showCashBalance =
                            settings?.showCashBalance ?? false;
                        if (showCashReceived || showCashBalance) {
                          return Column(
                            children: [
                              const SizedBox(height: 16),
                              _buildCashReceivedSection(
                                total,
                                isTablet,
                                width,
                                height,
                                controller,
                                showCashReceived: showCashReceived,
                                showCashBalance: showCashBalance,
                              ),
                            ],
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                  if (paymentMethod == "Credit") ...[
                    const SizedBox(height: 16),
                    Consumer<CustomerController>(
                      builder: (context, customerController, child) {
                        final selectedId = controller.customerId;
                        if (selectedId == null || controller.isWalkIn) {
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.orange.shade700,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Please select a customer for credit payment',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.orange.shade800,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        final customer = customerController.allCustomers
                            .where((c) => c.id == selectedId)
                            .firstOrNull;
                        if (customer == null) return const SizedBox.shrink();
                        final outstanding = customer.outstandingBalance ?? 0;
                        final creditLimit = customer.creditLimit ?? 0;
                        final available = creditLimit - outstanding.toDouble();
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Customer',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    customer.name ?? '',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Outstanding',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    '₹${outstanding.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: outstanding > 0
                                          ? Colors.red.shade600
                                          : Colors.green.shade600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Credit Limit',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    '₹${creditLimit.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              if (creditLimit > 0) ...[
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Available Credit',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    Text(
                                      '₹${available.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: available > 0
                                            ? Colors.green.shade600
                                            : Colors.red.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                  if (paymentMethod == "Split Payment" &&
                      controller.splitPayments.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildSplitPaymentSummary(total, height, controller),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceDiscountSection(
    PosSaleController controller,
    bool isTablet,
    double width,
    double height,
    TextEditingController textController,
  ) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.discount_rounded,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
              ),
              SizedBox(width: 10),
              AppText(
                text: 'Invoice Discount',
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              Spacer(),
              if (controller.invoiceDiscountPercent > 0) ...[
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '- ₹${controller.invoiceDiscountAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: TextField(
                    controller: textController,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryTextColor,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Enter discount %',
                      hintStyle: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 14,
                        fontWeight: FontWeight.normal,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: InputBorder.none,
                      suffixIcon: Padding(
                        padding: EdgeInsets.only(right: 12),
                        child: Icon(
                          Icons.percent,
                          size: 18,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      suffixIconConstraints: BoxConstraints(
                        minWidth: 30,
                        minHeight: 20,
                      ),
                    ),
                    onChanged: (value) {
                      final percent = double.tryParse(value) ?? 0.0;
                      controller.setInvoiceDiscountPercent(percent);
                    },
                  ),
                ),
              ),
              SizedBox(width: 10),
              // Quick discount chips
              _buildDiscountChip('5%', 5.0, controller, textController),
              SizedBox(width: 6),
              _buildDiscountChip('10%', 10.0, controller, textController),
              SizedBox(width: 6),
              _buildDiscountChip('15%', 15.0, controller, textController),
            ],
          ),
          // Show current discount info
          if (controller.invoiceDiscountPercent > 0) ...[
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primaryBlueColor.withOpacity(0.2),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: AppColors.primaryBlueColor,
                      ),
                      SizedBox(width: 8),
                      Text(
                        '${controller.invoiceDiscountPercent.toStringAsFixed(1)}% discount applied',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryBlueColor,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {
                      controller.clearInvoiceDiscount();
                      textController.clear();
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.red.shade600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDiscountChip(
    String label,
    double value,
    PosSaleController controller,
    TextEditingController textController,
  ) {
    final isSelected = controller.invoiceDiscountPercent == value;
    return GestureDetector(
      onTap: () {
        if (isSelected) {
          controller.clearInvoiceDiscount();
          textController.clear();
        } else {
          controller.setInvoiceDiscountPercent(value);
          textController.text = value.toStringAsFixed(0);
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: isSelected ? null : Border.all(color: Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  void _showUpiQrDialog(
    BuildContext context,
    double total,
    PaymentServicesController paymentController,
  ) {
    final template =
        paymentController.paymentServices?.upiDeepLinkTemplate ?? '';
    final upiData = template
        .replaceAll('{amount}', total.toStringAsFixed(2))
        .replaceAll('{transactionNote}', 'Payment');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.qr_code_2_rounded, color: AppColors.primaryBlueColor),
            SizedBox(width: 8),
            Text(
              'UPI QR Code',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Scan to pay ₹${total.toStringAsFixed(2)}',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: QrImageView(
                data: upiData.isNotEmpty ? upiData : 'upi://pay',
                version: QrVersions.auto,
                size: 200,
              ),
            ),
            if (paymentController.paymentServices?.selectedUPI?.isNotEmpty ==
                true) ...[
              SizedBox(height: 8),
              Text(
                'UPI ID: ${paymentController.paymentServices!.selectedUPI}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentChip({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    AppColors.primaryBlueColor,
                    AppColors.primaryBlueColor.withOpacity(0.8),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlueColor.withOpacity(0.3),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : Colors.grey.shade600,
            ),
            SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitPaymentSummary(
    double total,
    double height,
    PosSaleController controller,
  ) {
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryBlueColor.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.call_split_rounded,
                    size: 18,
                    color: AppColors.primaryBlueColor,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "Payment Breakdown",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => _showSplitPaymentDialog(total, controller),
                child: Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 16,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          ...controller.splitPayments.asMap().entries.map((entry) {
            final index = entry.key;
            final payment = entry.value;
            return Container(
              margin: EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      _getPaymentIcon(payment['paymentMethod']),
                      size: 14,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      payment['paymentMethod'],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  Text(
                    "₹${payment['amount'].toStringAsFixed(0)}",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                  SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      controller.removeSplitPayment(index);
                    },
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Colors.red.shade400,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget itemTotalButton(
    double subtotal,
    double taxAmount,
    double total,
    double discount,
  ) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final isTablet = size.shortestSide > 600;

    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey,
            offset: Offset(0, -2),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        vertical: isTablet ? 20 : height * 0.025,
        horizontal: isTablet ? 32 : width * 0.05,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sub Total, Discount & Tax Row
          Row(
            children: [
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      AppText(
                        text: "Sub:",
                        style: appTextStyle(
                          isTablet ? 13 : 11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      SizedBox(width: 3),
                      AppText(
                        text: "₹${subtotal.toStringAsFixed(2)}",
                        style: appTextStyle(
                          isTablet ? 13 : 11,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      if (discount > 0) ...[
                        SizedBox(width: 6),
                        SizedBox(
                          height: 14,
                          child: VerticalDivider(
                            color: AppColors.hintTextColor,
                            thickness: 1,
                          ),
                        ),
                        SizedBox(width: 6),
                        AppText(
                          text: "Disc:",
                          style: appTextStyle(
                            isTablet ? 13 : 11,
                            FontWeight.w600,
                            Colors.green[700]!,
                          ),
                        ),
                        SizedBox(width: 3),
                        AppText(
                          text: "-₹${discount.toStringAsFixed(2)}",
                          style: appTextStyle(
                            isTablet ? 13 : 11,
                            FontWeight.w700,
                            Colors.green[700]!,
                          ),
                        ),
                      ],
                      SizedBox(width: 6),
                      SizedBox(
                        height: 14,
                        child: VerticalDivider(
                          color: AppColors.hintTextColor,
                          thickness: 1,
                        ),
                      ),
                      SizedBox(width: 6),
                      AppText(
                        text: "Tax:",
                        style: appTextStyle(
                          isTablet ? 13 : 11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      SizedBox(width: 3),
                      AppText(
                        text: "₹${taxAmount.toStringAsFixed(2)}",
                        style: appTextStyle(
                          isTablet ? 13 : 11,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 8),
              AppText(
                text: "₹${total.toStringAsFixed(2)}",
                style: appTextStyle(
                  isTablet ? 18 : 16,
                  FontWeight.w800,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),

          SizedBox(height: isTablet ? 12 : height * 0.015),

          Divider(
            color: AppColors.hintTextColor.withOpacity(0.6),
            thickness: 1,
          ),

          SizedBox(height: isTablet ? 10 : height * 0.01),

          // Hold & Generate Bill Buttons
          Row(
            children: [
              // Hold Button
              Expanded(
                flex: 1,
                child: GestureDetector(
                  onTap: () => _onHoldSale(),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      vertical: isTablet ? 16 : height * 0.018,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.pause_circle_outline_rounded,
                            size: isTablet ? 20 : 18,
                            color: AppColors.primaryBlueColor,
                          ),
                          SizedBox(width: 6),
                          AppText(
                            text: "Hold",
                            style: appTextStyle(
                              isTablet ? 16 : 15,
                              FontWeight.w700,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(width: 12),

              // Generate Bill Button
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () async {
                    final addPosSaleController =
                        Provider.of<AddPosSaleController>(
                          context,
                          listen: false,
                        );
                    final posSaleController = Provider.of<PosSaleController>(
                      context,
                      listen: false,
                    );

                    // Validate cart is not empty
                    if (posSaleController.cart.isEmpty) {
                      return;
                    }

                    // Validate customer selection - must select a customer or walk-in option
                    if (posSaleController.customerId == null &&
                        !posSaleController.isWalkIn) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Please select a customer or choose Walk-In option',
                          ),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                          margin: EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                      return;
                    }

                    // Validate: Credit payment requires a customer to be selected (not Walk-In)
                    if (posSaleController.selectedPaymentMethod == "Credit" &&
                        (posSaleController.customerId == null ||
                            posSaleController.isWalkIn)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Credit payment requires a customer to be selected',
                          ),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                          margin: EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                      return;
                    }

                    // Validate split payment if selected
                    if (posSaleController.selectedPaymentMethod ==
                            "Split Payment" &&
                        posSaleController.splitPayments.isEmpty) {
                      return;
                    }

                    // Check general settings for cash validation
                    final generalSettingsController =
                        Provider.of<GeneralSettingsController>(
                          context,
                          listen: false,
                        );
                    final branchId = posSaleController.branchId;
                    final settings =
                        generalSettingsController.getGeneralSettings.isNotEmpty
                        ? generalSettingsController.getGeneralSettings
                              .firstWhere(
                                (s) => s.branchId == branchId,
                                orElse: () => generalSettingsController
                                    .getGeneralSettings
                                    .first,
                              )
                        : null;
                    final showCashReceived =
                        settings?.showCashReceived ?? false;
                    final printPreviewScreen =
                        settings?.printPreviewScreen ?? true;

                    // Validate cash received amount for cash payment (only if showCashReceived is enabled)
                    if (posSaleController.selectedPaymentMethod == "Cash" &&
                        showCashReceived &&
                        posSaleController.cashReceived <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Please enter the cash received amount',
                          ),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                          margin: EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                      return;
                    }

                    // Validate cash received is sufficient (only if showCashReceived is enabled)
                    if (posSaleController.selectedPaymentMethod == "Cash" &&
                        showCashReceived &&
                        !posSaleController.isCashSufficient) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Cash received (₹${posSaleController.cashReceived.toStringAsFixed(2)}) is less than total amount (₹${total.toStringAsFixed(2)})',
                          ),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                          margin: EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                      return;
                    }

                    // Stock validation (only when negative stock entry is disabled)
                    if (!posSaleController.branchNegativeStockEntry) {
                      final insufficientItems = <Map<String, dynamic>>[];
                      for (final cartItem in posSaleController.cart.values) {
                        final allowItemLevel =
                            cartItem.item.negativeStockEntry ?? false;
                        if (allowItemLevel) continue;
                        final available = cartItem.item.stock ?? 0.0;
                        if (cartItem.quantity > available) {
                          insufficientItems.add({
                            'name': cartItem.item.itemName ?? 'Item',
                            'available': available,
                            'required': cartItem.quantity,
                          });
                        }
                      }
                      if (insufficientItems.isNotEmpty) {
                        _showInsufficientStockDialog(
                          context,
                          insufficientItems,
                        );
                        return;
                      }
                    }

                    // Validate serial number selection for serial-tracked items
                    final serialValidationError = posSaleController
                        .validateSerialNumbersForSale();
                    if (serialValidationError != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(serialValidationError),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                          margin: EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                      return;
                    }

                    final response = await addPosSaleController.addPosSale(
                      context: context,
                      customerId: posSaleController.isWalkIn
                          ? null
                          : posSaleController.customerId,
                      branchId: posSaleController.branchId,
                      taxType: posSaleController.taxType,
                      cartItems: posSaleController.cart,
                      paymentMethod: posSaleController.selectedPaymentMethod,
                      splitPayments: posSaleController.splitPayments,
                      subtotal: subtotal,
                      tax: taxAmount,
                      total: total,
                      cashGiven:
                          posSaleController.selectedPaymentMethod == "Cash" &&
                              posSaleController.cashReceived > 0
                          ? posSaleController.cashReceived
                          : null,
                      invoiceDiscountPercent:
                          posSaleController.invoiceDiscountPercent,
                      quotationId: posSaleController.quotationId,
                    );

                    if (response != null && mounted) {
                      log('Response received: $response');
                      // Store cash info before clearing cart
                      final cashReceivedAmount =
                          posSaleController.selectedPaymentMethod == "Cash" &&
                              posSaleController.cashReceived > 0
                          ? posSaleController.cashReceived
                          : null;
                      final balanceGivenAmount = cashReceivedAmount != null
                          ? (cashReceivedAmount - total > 0
                                ? cashReceivedAmount - total
                                : null)
                          : null;

                      // Get bill number from response (API returns billNo)
                      final billNo = response['billNo']?.toString();
                      log('Bill No: $billNo');

                      if (OfflineManager.isOffline ||
                          response['message'] == 'Saved offline') {
                        // OFFLINE: print receipt from cart data, then navigate to fresh POS
                        log('Offline sale - printing from cart data');
                        // Capture cart data before clearing
                        final cartSnapshot = Map<int, CartItem>.from(
                          posSaleController.cart,
                        );
                        final paymentMethod =
                            posSaleController.selectedPaymentMethod;
                        final invoiceDiscount =
                            posSaleController.invoiceDiscountPercent;

                        await _printOfflineReceipt(
                          cartItems: cartSnapshot,
                          subtotal: subtotal,
                          taxAmount: taxAmount,
                          total: total,
                          paymentMethod: paymentMethod,
                          invoiceDiscountPercent: invoiceDiscount,
                          billNo: billNo,
                          cashReceived: cashReceivedAmount,
                          balanceGiven: balanceGivenAmount,
                          showCashReceived: showCashReceived,
                          showCashBalance: settings?.showCashBalance ?? false,
                        );

                        // Clear cart and navigate to fresh POS screen
                        posSaleController.clearCart();
                        if (mounted) {
                          Provider.of<NavigationController>(context, listen: false).clearSubMenu();
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const PosSalesScreen(),
                            ),
                            (route) => route.isFirst,
                          );
                        }
                      } else if (billNo != null) {
                        // ONLINE: clear cart and either open invoice preview or print directly
                        posSaleController.clearCart();
                        if (printPreviewScreen) {
                          log(
                            'Navigating to invoice screen with Bill No: $billNo',
                          );
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SaleInvoiceScreen(
                                invoiceId: billNo,
                                cashReceived: cashReceivedAmount,
                                balanceGiven: balanceGivenAmount,
                              ),
                            ),
                            result: true,
                          );
                        } else {
                          log(
                            'Print preview disabled, fetching invoice and printing directly',
                          );
                          await _fetchAndPrintReceipt(billNo);
                          if (mounted) {
                            Provider.of<NavigationController>(
                              context,
                              listen: false,
                            ).clearSubMenu();
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const PosSalesScreen(),
                              ),
                              (route) => route.isFirst,
                            );
                          }
                        }
                      } else {
                        log('No billNo in response');
                        if (mounted) {
                          Provider.of<NavigationController>(context, listen: false).clearSubMenu();
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const PosSalesScreen(),
                            ),
                            (route) => route.isFirst,
                          );
                        }
                      }
                    } else {
                      log('Response is null or widget not mounted');
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      vertical: isTablet ? 16 : height * 0.018,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: AppText(
                        text: "Generate Bill",
                        style: appTextStyle(
                          isTablet ? 16 : 15,
                          FontWeight.w700,
                          AppColors.whiteColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: isTablet ? 12 : height * 0.015),
        ],
      ),
    );
  }

  paymentMethodButton({
    required String title,
    required String icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : AppColors.hintTextColor.withOpacity(0.5),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            ColorFiltered(
              colorFilter: isSelected
                  ? ColorFilter.mode(
                      AppColors.primaryBlueColor,
                      BlendMode.srcIn,
                    )
                  : ColorFilter.mode(Colors.transparent, BlendMode.dst),
              child: Image.asset(
                icon,
                height: 20,
                width: 20,
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(width: 10),
            AppText(
              text: title,
              style: appTextStyle(
                14,
                FontWeight.w600,
                isSelected
                    ? AppColors.primaryBlueColor
                    : AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCashReceivedSection(
    double total,
    bool isTablet,
    double width,
    double height,
    PosSaleController controller, {
    bool showCashReceived = true,
    bool showCashBalance = true,
  }) {
    final balance = controller.cashBalance;
    final hasInput = controller.hasCashInput;

    return Container(
      padding: EdgeInsets.all(isTablet ? 14 : 12),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryBlueColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Total Amount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: "Cash Payment",
                style: appTextStyle(
                  14,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: AppText(
                  text: "Total: ₹${total.toStringAsFixed(2)}",
                  style: appTextStyle(
                    12,
                    FontWeight.w600,
                    AppColors.primaryBlueColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),

          // Input Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cash Received Input - only show if showCashReceived is true
              if (showCashReceived)
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "Cash Received",
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.hintTextColor,
                        ),
                      ),
                      SizedBox(height: 6),
                      TextField(
                        controller: _cashReceivedController,
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: appTextStyle(
                          15,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        decoration: InputDecoration(
                          prefixText: '₹ ',
                          prefixStyle: appTextStyle(
                            15,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          hintText: '0.00',
                          hintStyle: appTextStyle(
                            15,
                            FontWeight.w400,
                            AppColors.hintTextColor,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: AppColors.primaryBlueColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        onChanged: (value) {
                          controller.setCashReceived(
                            double.tryParse(value) ?? 0.0,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              if (showCashReceived && showCashBalance) SizedBox(width: 10),

              // Balance Display - only show if showCashBalance is true
              if (showCashBalance)
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "Balance",
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.hintTextColor,
                        ),
                      ),
                      SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: hasInput
                              ? (balance >= 0
                                    ? Colors.green.shade50
                                    : Colors.red.shade50)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: hasInput
                                ? (balance >= 0
                                      ? Colors.green.shade400
                                      : Colors.red.shade400)
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: AppText(
                          text: hasInput
                              ? (balance >= 0
                                    ? '₹ ${balance.toStringAsFixed(2)}'
                                    : '-₹ ${balance.abs().toStringAsFixed(2)}')
                              : '₹ 0.00',
                          style: appTextStyle(
                            15,
                            FontWeight.w600,
                            hasInput
                                ? (balance >= 0
                                      ? Colors.green.shade700
                                      : Colors.red.shade700)
                                : AppColors.hintTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          // Quick Amount Buttons - only show if showCashReceived is true
          if (showCashReceived) ...[
            SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: controller.getQuickAmountSuggestions().map((
                  suggestion,
                ) {
                  return Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: _buildQuickAmountButton(
                      suggestion['amount'],
                      suggestion['label'],
                      controller,
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickAmountButton(
    double amount,
    String label,
    PosSaleController controller,
  ) {
    final isSelected = controller.cashReceived == amount;
    return GestureDetector(
      onTap: () {
        controller.setCashReceived(amount);
        _cashReceivedController.text = amount.toStringAsFixed(0);
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : AppColors.whiteColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : Colors.grey.shade400,
          ),
        ),
        child: AppText(
          text: label,
          style: appTextStyle(
            11,
            FontWeight.w600,
            isSelected ? AppColors.whiteColor : AppColors.primaryTextColor,
          ),
        ),
      ),
    );
  }

  void _showSplitPaymentDialog(
    double totalAmount,
    PosSaleController posSaleController,
  ) {
    final TextEditingController amountController = TextEditingController();
    String selectedMethod = "Cash";
    String? creditError;
    List<Map<String, dynamic>> tempPayments = List.from(
      posSaleController.splitPayments,
    );

    // Get payment services controller to check enabled methods
    final paymentController = Provider.of<PaymentServicesController>(
      context,
      listen: false,
    );

    // Build available payment methods based on enabled services
    List<String> availableMethods = [];
    if (paymentController.cash) availableMethods.add("Cash");
    if (paymentController.card) availableMethods.add("Card");
    if (paymentController.upi) availableMethods.add("UPI");
    if (paymentController.credit) availableMethods.add("Credit");

    // Set default selected method to first available
    if (availableMethods.isNotEmpty) {
      selectedMethod = availableMethods.first;
    }

    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final remainingAmount =
                totalAmount -
                tempPayments.fold<double>(
                  0,
                  (sum, p) => sum + (p['amount'] as num).toDouble(),
                );
            final paidAmount = totalAmount - remainingAmount;
            final progress = totalAmount > 0 ? paidAmount / totalAmount : 0.0;

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              elevation: 16,
              backgroundColor: Colors.transparent,
              child: Container(
                constraints: BoxConstraints(maxWidth: 420, maxHeight: 650),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 30,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header with gradient
                    Container(
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryBlueColor,
                            AppColors.primaryBlueColor.withOpacity(0.85),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.call_split_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Split Payment",
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      "Divide payment across multiple methods",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  padding: EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 20),
                          // Progress indicator
                          Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "₹${paidAmount.toStringAsFixed(0)} paid",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    "₹${totalAmount.toStringAsFixed(0)} total",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: progress.clamp(0.0, 1.0),
                                  backgroundColor: Colors.white.withOpacity(
                                    0.3,
                                  ),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    remainingAmount <= 0
                                        ? Colors.greenAccent
                                        : Colors.white,
                                  ),
                                  minHeight: 8,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Content
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Remaining amount card
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: remainingAmount > 0
                                      ? [
                                          Colors.orange.shade50,
                                          Colors.orange.shade100.withOpacity(
                                            0.5,
                                          ),
                                        ]
                                      : [
                                          Colors.green.shade50,
                                          Colors.green.shade100.withOpacity(
                                            0.5,
                                          ),
                                        ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: remainingAmount > 0
                                      ? Colors.orange.shade200
                                      : Colors.green.shade200,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: remainingAmount > 0
                                          ? Colors.orange.shade100
                                          : Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      remainingAmount > 0
                                          ? Icons.pending_rounded
                                          : Icons.check_circle_rounded,
                                      color: remainingAmount > 0
                                          ? Colors.orange.shade700
                                          : Colors.green.shade700,
                                      size: 24,
                                    ),
                                  ),
                                  SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          remainingAmount > 0
                                              ? "Remaining to pay"
                                              : "Payment Complete!",
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          "₹${remainingAmount.abs().toStringAsFixed(2)}",
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: remainingAmount > 0
                                                ? Colors.orange.shade700
                                                : Colors.green.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 20),

                            // Add Payment Section
                            if (remainingAmount > 0 &&
                                availableMethods.isNotEmpty) ...[
                              Text(
                                "Add Payment",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryTextColor,
                                ),
                              ),
                              SizedBox(height: 12),
                              // Payment method chips
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: availableMethods.map((method) {
                                  final isSelected = selectedMethod == method;
                                  return GestureDetector(
                                    onTap: () {
                                      setDialogState(() {
                                        selectedMethod = method;
                                        creditError = null;
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration: Duration(milliseconds: 200),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: isSelected
                                            ? LinearGradient(
                                                colors: [
                                                  AppColors.primaryBlueColor,
                                                  AppColors.primaryBlueColor
                                                      .withOpacity(0.8),
                                                ],
                                              )
                                            : null,
                                        color: isSelected
                                            ? null
                                            : Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: isSelected
                                            ? [
                                                BoxShadow(
                                                  color: AppColors
                                                      .primaryBlueColor
                                                      .withOpacity(0.3),
                                                  blurRadius: 8,
                                                  offset: Offset(0, 3),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _getPaymentIcon(method),
                                            size: 18,
                                            color: isSelected
                                                ? Colors.white
                                                : Colors.grey.shade600,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            method,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: isSelected
                                                  ? Colors.white
                                                  : Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              SizedBox(height: 16),
                              // Amount input with quick buttons
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade50,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: Colors.grey.shade200,
                                        ),
                                      ),
                                      child: TextField(
                                        controller: amountController,
                                        keyboardType:
                                            TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        decoration: InputDecoration(
                                          prefixText: '₹ ',
                                          prefixStyle: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primaryTextColor,
                                          ),
                                          hintText: "0.00",
                                          hintStyle: TextStyle(
                                            color: Colors.grey.shade400,
                                          ),
                                          border: InputBorder.none,
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  GestureDetector(
                                    onTap: () {
                                      final amount = double.tryParse(
                                        amountController.text,
                                      );
                                      if (amount != null && amount > 0) {
                                        // Validate: Credit payment requires a customer to be selected
                                        if (selectedMethod == "Credit" &&
                                            (posSaleController.customerId ==
                                                    null ||
                                                posSaleController.isWalkIn)) {
                                          setDialogState(() {
                                            creditError =
                                                'Credit payment requires a customer to be selected';
                                          });
                                          return;
                                        }
                                        final currentTotal = tempPayments
                                            .fold<double>(
                                              0,
                                              (sum, p) =>
                                                  sum +
                                                  (p['amount'] as num)
                                                      .toDouble(),
                                            );
                                        if (currentTotal + amount >
                                            totalAmount + 1) {
                                          return;
                                        }
                                        setDialogState(() {
                                          tempPayments.add({
                                            'paymentMethod': selectedMethod,
                                            'amount': amount,
                                          });
                                          amountController.clear();
                                          creditError = null;
                                        });
                                      }
                                    },
                                    child: Container(
                                      padding: EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppColors.primaryBlueColor,
                                            AppColors.primaryBlueColor
                                                .withOpacity(0.8),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primaryBlueColor
                                                .withOpacity(0.3),
                                            blurRadius: 8,
                                            offset: Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        Icons.add_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (creditError != null) ...[
                                SizedBox(height: 8),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.red.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        color: Colors.red.shade700,
                                        size: 16,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          creditError!,
                                          style: TextStyle(
                                            color: Colors.red.shade700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              SizedBox(height: 10),
                              // Quick amount buttons
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _buildSplitQuickButton(
                                      "Remaining",
                                      remainingAmount,
                                      amountController,
                                      setDialogState,
                                    ),
                                    SizedBox(width: 8),
                                    _buildSplitQuickButton(
                                      "Half",
                                      remainingAmount / 2,
                                      amountController,
                                      setDialogState,
                                    ),
                                    SizedBox(width: 8),
                                    _buildSplitQuickButton(
                                      "₹500",
                                      500,
                                      amountController,
                                      setDialogState,
                                    ),
                                    SizedBox(width: 8),
                                    _buildSplitQuickButton(
                                      "₹1000",
                                      1000,
                                      amountController,
                                      setDialogState,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 20),
                            ],

                            // Added payments list
                            if (tempPayments.isNotEmpty) ...[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Payment Breakdown",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryTextColor,
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryBlueColor
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      "${tempPayments.length} payment${tempPayments.length > 1 ? 's' : ''}",
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryBlueColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 12),
                              ...tempPayments.asMap().entries.map((entry) {
                                final index = entry.key;
                                final payment = entry.value;
                                return Container(
                                  margin: EdgeInsets.only(bottom: 10),
                                  padding: EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.grey.shade200,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.03),
                                        blurRadius: 8,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              AppColors.primaryBlueColor
                                                  .withOpacity(0.15),
                                              AppColors.primaryBlueColor
                                                  .withOpacity(0.05),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Icon(
                                          _getPaymentIcon(
                                            payment['paymentMethod'],
                                          ),
                                          size: 20,
                                          color: AppColors.primaryBlueColor,
                                        ),
                                      ),
                                      SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              payment['paymentMethod'],
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color:
                                                    AppColors.primaryTextColor,
                                              ),
                                            ),
                                            SizedBox(height: 2),
                                            Text(
                                              "Payment ${index + 1}",
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w400,
                                                color: Colors.grey.shade500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        "₹${payment['amount'].toStringAsFixed(0)}",
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryBlueColor,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      GestureDetector(
                                        onTap: () {
                                          setDialogState(() {
                                            tempPayments.removeAt(index);
                                          });
                                        },
                                        child: Container(
                                          padding: EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade50,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.close_rounded,
                                            size: 16,
                                            color: Colors.red.shade400,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ] else ...[
                              // Empty state
                              Container(
                                padding: EdgeInsets.symmetric(vertical: 30),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade100,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.payments_outlined,
                                          size: 40,
                                          color: Colors.grey.shade400,
                                        ),
                                      ),
                                      SizedBox(height: 14),
                                      Text(
                                        "No payments added yet",
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        "Add payments using the options above",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Bottom action buttons
                    Container(
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(24),
                          bottomRight: Radius.circular(24),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    "Cancel",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: Builder(
                              builder: (context) {
                                final isValid =
                                    tempPayments.isNotEmpty &&
                                    remainingAmount.abs() < 1;
                                return GestureDetector(
                                  onTap: isValid
                                      ? () {
                                          posSaleController.setSplitPayments(
                                            List.from(tempPayments),
                                          );
                                          Navigator.pop(context);
                                        }
                                      : null,
                                  child: AnimatedContainer(
                                    duration: Duration(milliseconds: 200),
                                    padding: EdgeInsets.symmetric(vertical: 14),
                                    decoration: BoxDecoration(
                                      gradient: isValid
                                          ? LinearGradient(
                                              colors: [
                                                Colors.green.shade500,
                                                Colors.green.shade600,
                                              ],
                                            )
                                          : null,
                                      color: isValid
                                          ? null
                                          : Colors.grey.shade300,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: isValid
                                          ? [
                                              BoxShadow(
                                                color: Colors.green.withOpacity(
                                                  0.3,
                                                ),
                                                blurRadius: 8,
                                                offset: Offset(0, 3),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.check_circle_rounded,
                                            color: isValid
                                                ? Colors.white
                                                : Colors.grey.shade500,
                                            size: 20,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            "Confirm Payment",
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: isValid
                                                  ? Colors.white
                                                  : Colors.grey.shade500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSplitQuickButton(
    String label,
    double amount,
    TextEditingController controller,
    StateSetter setDialogState,
  ) {
    return GestureDetector(
      onTap: () {
        setDialogState(() {
          controller.text = amount.toStringAsFixed(2);
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primaryBlueColor.withOpacity(0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryBlueColor,
          ),
        ),
      ),
    );
  }

  IconData _getPaymentIcon(String method) {
    switch (method) {
      case 'Cash':
        return Icons.money;
      case 'Card':
      case 'Credit':
        return Icons.credit_card;
      case 'UPI':
        return Icons.qr_code;
      default:
        return Icons.payment;
    }
  }
}
