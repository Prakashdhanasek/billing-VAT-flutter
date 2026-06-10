import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:accounting_flutter/model/response_model/master_reponse_model/get_invoice_response_model.dart';
import 'package:accounting_flutter/model/response_model/invoice_response_model/whatsapp_share_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_invoice_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetBranchDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/views/tools_screens/printer_configuration_screen/ui/printer_configuration_screen.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class SaleInvoiceScreen extends StatefulWidget {
  /// Pass invoice data directly (from create sale response)
  final Map<String, dynamic>? invoiceData;

  /// Or pass invoice ID to fetch from API
  final String? invoiceId;

  /// Cash received from customer (for cash payments)
  final double? cashReceived;

  /// Balance given to customer (change)
  final double? balanceGiven;

  /// Whether the screen was opened from editing an invoice
  final bool isFromEdit;

  const SaleInvoiceScreen({
    super.key,
    this.invoiceData,
    this.invoiceId,
    this.cashReceived,
    this.balanceGiven,
    this.isFromEdit = false,
  }) : assert(
         invoiceData != null || invoiceId != null,
         'Either invoiceData or invoiceId must be provided',
       );

  @override
  State<SaleInvoiceScreen> createState() => _SaleInvoiceScreenState();
}

class _SaleInvoiceScreenState extends State<SaleInvoiceScreen> {
  GetInvoiceResponseModel? _invoice;
  GetStoreDetails? _storeDetails;
  Branch? _branchDetails;
  bool _isLoading = false;
  bool _useRegionalLanguage = false;
  bool _showCashReceived = false;
  bool _showCashBalance = false;
  bool _showReceiptPreview = true;
  final ThermalPrintService _thermalPrintService = ThermalPrintService();
  final TextEditingController _sharePhoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeInvoice();
    _thermalPrintService.init();
    _fetchStoreDetails();
    _fetchGeneralSettings();
  }

  @override
  void dispose() {
    _sharePhoneController.dispose();
    super.dispose();
  }

  Future<void> _fetchStoreDetails() async {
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

    // Offline: load from local DB
    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);
        final store = await dao.getFirstStore();
        if (store != null && mounted) {
          setState(() {
            _storeDetails = GetStoreDetails(
              storeName: store.storeName,
              address: store.address,
              city: store.city,
              phone: store.phone,
              email: store.email,
              gstin: store.gstin,
            );
          });
        }
      } catch (_) {}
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

  void _initializeInvoice() {
    if (widget.invoiceData != null) {
      // Parse from provided data
      _invoice = GetInvoiceResponseModel.fromJson(widget.invoiceData!);
      // Fetch branch details after invoice is loaded
      if (_invoice?.branchId != null) {
        _fetchBranchDetails(_invoice!.branchId!);
      }
    } else if (widget.invoiceId != null) {
      // Fetch from API
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fetchInvoice();
      });
    }
  }

  Future<void> _fetchBranchDetails(int branchId) async {
    // Offline: load from local DB
    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);
        final localBranch = await dao.getBranch(branchId);
        if (localBranch != null && mounted) {
          setState(() {
            _branchDetails = Branch(
              id: localBranch.id,
              storeId: localBranch.storeId,
              branchName: localBranch.branchName,
              address: localBranch.address,
              city: localBranch.city,
              state: localBranch.state,
              pincode: localBranch.pincode,
            );
          });
        }
      } catch (_) {}
      return;
    }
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

  Future<void> _fetchGeneralSettings() async {
    try {
      final controller = Provider.of<GeneralSettingsController>(
        context,
        listen: false,
      );

      // Fetch if not already loaded
      if (controller.getGeneralSettings.isEmpty) {
        await controller.fetchGeneralSettings(context: context);
      }

      if (mounted && controller.getGeneralSettings.isNotEmpty) {
        // Find settings for current branch or use first one
        final branchId = _invoice?.branchId;
        final settings = controller.getGeneralSettings.firstWhere(
          (s) => s.branchId == branchId,
          orElse: () => controller.getGeneralSettings.first,
        );

        setState(() {
          _showCashReceived = settings.showCashReceived ?? false;
          _showCashBalance = settings.showCashBalance ?? false;
          _showReceiptPreview = settings.receiptPreview ?? true;
        });
      }
    } catch (e) {
      // Silent fail - will use default values (false)
    }
  }

  Future<void> _fetchInvoice() async {
    setState(() => _isLoading = true);

    final controller = Provider.of<PosInvoiceController>(
      context,
      listen: false,
    );
    final invoice = await controller.getInvoiceDetails(
      context: context,
      invoiceId: widget.invoiceId!,
      showLoader: false,
    );

    if (mounted) {
      setState(() {
        _invoice = invoice;
        _isLoading = false;
      });

      // Fetch branch details after invoice is loaded
      if (_invoice?.branchId != null) {
        _fetchBranchDetails(_invoice!.branchId!);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    final isTablet = size.shortestSide > 600;
    final isLandscape = width > height;

    if (_isLoading) {
      return Scaffold(
        appBar: CustomAppBar(title: "Invoice", centerTitle: true),
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryBlueColor),
        ),
      );
    }

    if (_invoice == null) {
      return Scaffold(
        appBar: CustomAppBar(title: "Invoice", centerTitle: true),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: AppColors.hintTextColor,
              ),
              SizedBox(height: 16),
              AppText(
                text: "Invoice not found",
                style: appTextStyle(
                  16,
                  FontWeight.w500,
                  AppColors.hintTextColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Use model data
    final billNo = _invoice!.billNo ?? 'N/A';
    final customerName = _invoice!.customerName?.trim();
    final billDate = _formatDate(_invoice!.billDates);
    final paymentMethod = _invoice!.paymentMethod ?? 'N/A';
    final subtotal = _invoice!.subtotal ?? 0.0;
    final tax = _invoice!.tax ?? 0.0;
    final total = _invoice!.total ?? 0.0;
    final taxType = _invoice!.taxType;
    final cgstAmount = _invoice!.cgstAmount ?? 0.0;
    final sgstAmount = _invoice!.sgstAmount ?? 0.0;
    final igstAmount = _invoice!.igstAmount ?? 0.0;
    final totalSavings = _invoice!.totalSavings ?? 0.0;
    final invoiceDiscount = _invoice!.discount ?? 0.0;
    final invoiceDiscountPercent = _invoice!.invoiceDiscountPercent ?? 0.0;
    final items = _invoice!.items ?? [];
    final paymentDetails = _invoice!.paymentDetails;

    return Scaffold(
      appBar: CustomAppBar(
        title: "Invoice",
        centerTitle: true,
        callback: () {
          // Navigate back to POS Sales screen
          Navigator.pop(context);
        },
      ),
      body: isTablet && isLandscape
          ? _buildTabletLandscapeBody(
              width, height, isTablet,
              billNo, billDate, customerName,
              items, paymentMethod, paymentDetails,
              subtotal, tax, total, taxType,
              cgstAmount, sgstAmount, igstAmount,
              totalSavings, invoiceDiscount, invoiceDiscountPercent,
            )
          : SingleChildScrollView(
        child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 32 : width * 0.04,
                vertical: isTablet ? 24 : height * 0.02,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              // Invoice Header Card
              _buildInvoiceHeader(
                width,
                height,
                billNo,
                billDate,
                customerName,
                isTablet,
              ),

              SizedBox(height: isTablet ? 20 : height * 0.02),

              // Items Section
              _buildItemsSection(width, height, items, isTablet),

              SizedBox(height: isTablet ? 20 : height * 0.02),

              // Payment Details Section (for Split Payment)
              if (paymentMethod == 'Split Payment' && paymentDetails != null)
                _buildPaymentDetailsSection(
                  width,
                  height,
                  paymentDetails,
                  isTablet,
                ),

              if (paymentMethod == 'Split Payment' && paymentDetails != null)
                SizedBox(height: isTablet ? 20 : height * 0.02),

              // Summary Section
              _buildSummarySection(
                width,
                height,
                items,
                subtotal,
                tax,
                total,
                taxType,
                cgstAmount,
                sgstAmount,
                igstAmount,
                totalSavings,
                paymentMethod,
                isTablet,
                invoiceDiscount: invoiceDiscount,
                invoiceDiscountPercent: invoiceDiscountPercent,
              ),

              SizedBox(height: isTablet ? 24 : height * 0.03),

              // Action Buttons
              _buildActionButtons(context, width, height, isTablet),
            ],
          ),
        ),
      ),
    );
  }

  /// Tablet landscape: two-column layout — header+items left, summary+actions right
  Widget _buildTabletLandscapeBody(
    double width, double height, bool isTablet,
    String billNo, String billDate, String? customerName,
    List<InvoiceItem> items, String paymentMethod, dynamic paymentDetails,
    double subtotal, double tax, double total, String? taxType,
    double cgstAmount, double sgstAmount, double igstAmount,
    double totalSavings, double invoiceDiscount, double invoiceDiscountPercent,
  ) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left column: Header + Items
          Expanded(
            flex: 5,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInvoiceHeader(
                    width, height, billNo, billDate, customerName, isTablet,
                  ),
                  const SizedBox(height: 20),
                  _buildItemsSection(width, height, items, isTablet),
                  if (paymentMethod == 'Split Payment' && paymentDetails != null) ...[
                    const SizedBox(height: 20),
                    _buildPaymentDetailsSection(width, height, paymentDetails, isTablet),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 24),
          // Right column: Summary + Actions
          Expanded(
            flex: 4,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummarySection(
                    width, height, items, subtotal, tax, total,
                    taxType, cgstAmount, sgstAmount, igstAmount,
                    totalSavings, paymentMethod, isTablet,
                    invoiceDiscount: invoiceDiscount,
                    invoiceDiscountPercent: invoiceDiscountPercent,
                  ),
                  const SizedBox(height: 24),
                  _buildActionButtons(context, width, height, isTablet),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceHeader(
    double width,
    double height,
    String billNo,
    String billDate,
    String? customerName,
    bool isTablet,
  ) {
    return Container(
      width: width,
      padding: EdgeInsets.all(isTablet ? 24 : width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Success Icon
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle,
              color: Colors.green,
              size: isTablet ? 56 : 48,
            ),
          ),
          SizedBox(height: isTablet ? 12 : height * 0.015),
          AppText(
            text: "Sale Completed!",
            style: appTextStyle(
              isTablet ? 20 : 18,
              FontWeight.w700,
              Colors.green,
            ),
          ),
          SizedBox(height: isTablet ? 16 : height * 0.02),
          Divider(color: AppColors.hintTextColor.withOpacity(0.5)),
          SizedBox(height: isTablet ? 12 : height * 0.015),

          // Invoice Details
          _buildDetailRow("Invoice No.", billNo, isTablet),
          SizedBox(height: isTablet ? 8 : height * 0.01),
          _buildDetailRow("Date", billDate, isTablet),
          SizedBox(height: isTablet ? 8 : height * 0.01),
          _buildDetailRow(
            "Customer",
            (customerName?.isNotEmpty ?? false)
                ? customerName!
                : "Walk-In Customer",
            isTablet,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, bool isTablet) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(
            isTablet ? 15 : 14,
            FontWeight.w500,
            AppColors.mediumGrey,
          ),
        ),
        AppText(
          text: value,
          style: appTextStyle(
            isTablet ? 15 : 14,
            FontWeight.w600,
            AppColors.primaryTextColor,
          ),
        ),
      ],
    );
  }

  Widget _buildItemsSection(
    double width,
    double height,
    List<InvoiceItem> items,
    bool isTablet,
  ) {
    return Container(
      width: width,
      padding: EdgeInsets.all(isTablet ? 24 : width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: "Items (${items.length})",
            style: appTextStyle(
              isTablet ? 18 : 16,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          SizedBox(height: isTablet ? 12 : height * 0.015),
          Divider(color: AppColors.hintTextColor.withOpacity(0.5)),

          // Table Header
          Padding(
            padding: EdgeInsets.symmetric(
              vertical: isTablet ? 10 : height * 0.01,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: AppText(
                    text: "Item",
                    style: appTextStyle(
                      isTablet ? 13 : 12,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: AppText(
                    text: "Qty",
                    style: appTextStyle(
                      isTablet ? 13 : 12,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: "MRP",
                    style: appTextStyle(
                      isTablet ? 13 : 12,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: "Rate",
                    style: appTextStyle(
                      isTablet ? 13 : 12,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: AppText(
                    text: "Amount",
                    style: appTextStyle(
                      isTablet ? 13 : 12,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),

          // Items List
          ...items
              .map((item) => _buildItemRow(item, height, isTablet))
              .toList(),
        ],
      ),
    );
  }

  Widget _buildItemRow(InvoiceItem item, double height, bool isTablet) {
    final baseItemName = item.itemName ?? 'Unknown Item';
    // Show variant name if available
    final variantName = item.variantName;
    final itemName = (variantName != null && variantName.isNotEmpty)
        ? '$baseItemName ($variantName)'
        : baseItemName;
    final quantity = item.quantity ?? 0;
    final mrp = item.mrp ?? item.rate ?? 0.0;
    final rate = item.rate ?? 0.0;
    final amount = item.amount ?? 0.0;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: isTablet ? 10 : height * 0.01),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Tooltip(
              message: itemName,
              child: AppText(
                text: itemName,
                style: appTextStyle(
                  isTablet ? 14 : 13,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: AppText(
              text: quantity.toString(),
              style: appTextStyle(
                isTablet ? 14 : 13,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: AppText(
              text: "₹${mrp.toStringAsFixed(0)}",
              style: appTextStyle(
                isTablet ? 14 : 13,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 2,
            child: AppText(
              text: "₹${rate.toStringAsFixed(0)}",
              style: appTextStyle(
                isTablet ? 14 : 13,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 2,
            child: AppText(
              text: "₹${amount.toStringAsFixed(2)}",
              style: appTextStyle(
                isTablet ? 14 : 13,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentDetailsSection(
    double width,
    double height,
    List<InvoicePaymentDetail> paymentDetails,
    bool isTablet,
  ) {
    return Container(
      width: width,
      padding: EdgeInsets.all(isTablet ? 20 : width * 0.04),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryBlueColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: "Payment Breakdown",
            style: appTextStyle(
              isTablet ? 16 : 14,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          SizedBox(height: isTablet ? 12 : height * 0.015),
          ...paymentDetails.map((payment) {
            final method = payment.paymentMethod ?? 'Unknown';
            final amount = payment.amount ?? 0.0;
            return Padding(
              padding: EdgeInsets.symmetric(
                vertical: isTablet ? 6 : height * 0.005,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getPaymentIcon(method),
                        size: 18,
                        color: AppColors.primaryBlueColor,
                      ),
                      SizedBox(width: 8),
                      AppText(
                        text: method,
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                  AppText(
                    text: "₹${amount.toStringAsFixed(2)}",
                    style: appTextStyle(
                      13,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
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

  Widget _buildSummarySection(
    double width,
    double height,
    List<InvoiceItem> items,
    double subtotal,
    double tax,
    double total,
    String? taxType,
    double cgstAmount,
    double sgstAmount,
    double igstAmount,
    double totalSavings,
    String paymentMethod,
    bool isTablet, {
    double invoiceDiscount = 0.0,
    double invoiceDiscountPercent = 0.0,
  }) {
    // Calculate total MRP from items
    final totalMrp = items.fold(0.0, (sum, item) {
      final mrp = item.mrp ?? item.rate ?? 0.0;
      final quantity = (item.quantity ?? 0).toDouble();
      return sum + (mrp * quantity);
    });

    return Container(
      width: width,
      padding: EdgeInsets.all(isTablet ? 24 : width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Total MRP
          _buildSummaryRow(
            "Total MRP",
            "₹${totalMrp.toStringAsFixed(2)}",
            isTablet,
          ),
          SizedBox(height: isTablet ? 8 : height * 0.01),
          _buildSummaryRow(
            "Subtotal",
            "₹${subtotal.toStringAsFixed(2)}",
            isTablet,
          ),
          SizedBox(height: isTablet ? 8 : height * 0.01),
          if (_calculateTotalDiscount(items) > 0) ...[
            _buildSummaryRow(
              "Item Discount",
              "-₹${_calculateTotalDiscount(items).toStringAsFixed(2)}",
              isTablet,
              valueColor: Colors.red,
            ),
            SizedBox(height: isTablet ? 8 : height * 0.01),
          ],
          // Invoice-level discount
          if (invoiceDiscount > 0) ...[
            _buildSummaryRow(
              "Invoice Discount (${invoiceDiscountPercent.toStringAsFixed(1)}%)",
              "-₹${invoiceDiscount.toStringAsFixed(2)}",
              isTablet,
              valueColor: Colors.red,
            ),
            SizedBox(height: isTablet ? 8 : height * 0.01),
          ],
          // Show tax breakdown based on tax type
          if (taxType == 'GST') ...[
            _buildSummaryRow(
              "CGST",
              "₹${cgstAmount.toStringAsFixed(2)}",
              isTablet,
            ),
            SizedBox(height: isTablet ? 8 : height * 0.01),
            _buildSummaryRow(
              "SGST",
              "₹${sgstAmount.toStringAsFixed(2)}",
              isTablet,
            ),
            SizedBox(height: isTablet ? 8 : height * 0.01),
          ] else if (taxType == 'IGST') ...[
            _buildSummaryRow(
              "IGST",
              "₹${igstAmount.toStringAsFixed(2)}",
              isTablet,
            ),
            SizedBox(height: isTablet ? 8 : height * 0.01),
          ] else ...[
            // Fallback to generic tax if taxType is not specified
            _buildSummaryRow("Tax", "₹${tax.toStringAsFixed(2)}", isTablet),
            SizedBox(height: isTablet ? 8 : height * 0.01),
          ],
          _buildSummaryRow("Payment Method", paymentMethod, isTablet),
          SizedBox(height: isTablet ? 12 : height * 0.015),
          Divider(color: AppColors.hintTextColor.withOpacity(0.5)),
          SizedBox(height: isTablet ? 12 : height * 0.015),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: "Total",
                style: appTextStyle(
                  isTablet ? 20 : 18,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
              AppText(
                text: "₹${total.toStringAsFixed(2)}",
                style: appTextStyle(
                  isTablet ? 22 : 20,
                  FontWeight.w800,
                  AppColors.primaryBlueColor,
                ),
              ),
            ],
          ),
          // Cash Received and Balance Given (for cash payments) - only show if settings allow
          if ((_showCashReceived || _showCashBalance) &&
              _getCashReceived() != null &&
              _getCashReceived()! > 0) ...[
            SizedBox(height: isTablet ? 12 : height * 0.015),
            Divider(color: AppColors.hintTextColor.withOpacity(0.5)),
            SizedBox(height: isTablet ? 12 : height * 0.015),
            if (_showCashReceived)
              _buildSummaryRow(
                "Cash Received",
                "₹${_getCashReceived()!.toStringAsFixed(2)}",
                isTablet,
                valueColor: AppColors.primaryTextColor,
              ),
            if (_showCashReceived && _showCashBalance)
              SizedBox(height: isTablet ? 8 : height * 0.01),
            if (_showCashBalance)
              _buildSummaryRow(
                "Balance Given",
                "₹${_getBalanceGiven()?.toStringAsFixed(2) ?? '0.00'}",
                isTablet,
                valueColor: Colors.orange,
              ),
          ],
          // Total Savings
          if (totalSavings > 0) ...[
            SizedBox(height: isTablet ? 12 : height * 0.015),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 16 : 12,
                vertical: isTablet ? 10 : 8,
              ),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.savings_outlined,
                    color: Colors.green,
                    size: isTablet ? 20 : 18,
                  ),
                  SizedBox(width: 8),
                  AppText(
                    text: "You saved ₹${totalSavings.toStringAsFixed(2)}!",
                    style: appTextStyle(
                      isTablet ? 15 : 14,
                      FontWeight.w600,
                      Colors.green,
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

  Widget _buildSummaryRow(
    String label,
    String value,
    bool isTablet, {
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(
            isTablet ? 15 : 14,
            FontWeight.w500,
            AppColors.mediumGrey,
          ),
        ),
        AppText(
          text: value,
          style: appTextStyle(
            isTablet ? 15 : 14,
            FontWeight.w600,
            valueColor ?? AppColors.primaryTextColor,
          ),
        ),
      ],
    );
  }

  double _calculateTotalDiscount(List<InvoiceItem> items) {
    return items.fold(0.0, (sum, item) {
      final quantity = (item.quantity ?? 0).toDouble();
      final rate = item.rate ?? 0.0;
      final discountPercent = item.discountPercent ?? 0.0;

      // Prefer new API field: percentage-based discount
      if (discountPercent > 0) {
        return sum + ((rate * quantity) * (discountPercent / 100));
      }

      // Fallback for legacy API: amount-based discount
      final discountAmount = item.discount ?? 0.0;
      return sum + (discountAmount * quantity);
    });
  }

  // Get cash received from API response
  double? _getCashReceived() {
    return _invoice?.cashGiven;
  }

  // Get balance given from API response
  double? _getBalanceGiven() {
    return _invoice?.balanceGiven;
  }

  Widget _buildActionButtons(
    BuildContext context,
    double width,
    double height,
    bool isTablet,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _printInvoice(),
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
                          Icons.print_outlined,
                          color: AppColors.primaryBlueColor,
                          size: isTablet ? 22 : 20,
                        ),
                        SizedBox(width: 8),
                        AppText(
                          text: "Print",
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
            SizedBox(width: isTablet ? 16 : width * 0.03),
            Expanded(
              child: GestureDetector(
                onTap: () => _shareInvoice(),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    vertical: isTablet ? 16 : height * 0.018,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.whiteColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.green, width: 2),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.share_outlined,
                          color: Colors.green,
                          size: isTablet ? 22 : 20,
                        ),
                        SizedBox(width: 8),
                        AppText(
                          text: "Share",
                          style: appTextStyle(
                            isTablet ? 16 : 15,
                            FontWeight.w700,
                            Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (!widget.isFromEdit) ...[
          SizedBox(height: isTablet ? 12 : height * 0.015),
          SizedBox(
            width: width,
            child: GestureDetector(
              onTap: () {
                // Navigate back to POS Sales screen
                Navigator.pop(context);
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  vertical: isTablet ? 16 : height * 0.018,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_circle_outline,
                        color: AppColors.whiteColor,
                        size: isTablet ? 22 : 20,
                      ),
                      SizedBox(width: 8),
                      AppText(
                        text: "New Sale",
                        style: appTextStyle(
                          isTablet ? 16 : 15,
                          FontWeight.w700,
                          AppColors.whiteColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<pw.MemoryImage?> _loadPdfLogo() async {
    final logoPath = _resolveLogoPath();
    if (logoPath == null || logoPath.isEmpty) return null;

    try {
      if (logoPath.startsWith('http://') || logoPath.startsWith('https://')) {
        final response = await http.get(Uri.parse(logoPath));
        if (response.statusCode == 200) {
          return pw.MemoryImage(response.bodyBytes);
        }
      } else if (logoPath.startsWith('assets/')) {
        final data = await rootBundle.load(logoPath);
        return pw.MemoryImage(data.buffer.asUint8List());
      } else {
        final file = File(logoPath);
        if (await file.exists()) {
          return pw.MemoryImage(await file.readAsBytes());
        }
      }
    } catch (e) {
      // Logo loading failed, continue without logo
    }
    return null;
  }

  Future<pw.Document> _generatePdfDocument() async {
    final pdf = pw.Document();

    // Load logo
    final logo = await _loadPdfLogo();

    // Store/Company details
    final invoiceStore = _invoice?.storeDetails;
    final storeName =
        invoiceStore?.storeName ?? _storeDetails?.storeName ?? 'Store';
    final storePhone = invoiceStore?.phone ?? _storeDetails?.phone;
    final storeEmail = invoiceStore?.email ?? _storeDetails?.email;
    final storeGstin = invoiceStore?.gstin ?? _storeDetails?.gstin;

    // Build store address
    String? storeAddress;
    if (_branchDetails != null) {
      final parts = <String>[];
      if (_branchDetails!.address != null &&
          _branchDetails!.address!.isNotEmpty) {
        parts.add(_branchDetails!.address!);
      }
      if (_branchDetails!.city != null && _branchDetails!.city!.isNotEmpty) {
        parts.add(_branchDetails!.city!);
      }
      if (_branchDetails!.state != null && _branchDetails!.state!.isNotEmpty) {
        parts.add(_branchDetails!.state!);
      }
      if (_branchDetails!.pincode != null &&
          _branchDetails!.pincode!.isNotEmpty) {
        parts.add(_branchDetails!.pincode!);
      }
      storeAddress = parts.join(', ');
    }

    final billNo = _invoice!.billNo ?? 'N/A';
    final customerName = _invoice!.customerName?.trim();
    final billDate = _formatDate(_invoice!.billDates);
    final paymentMethod = _invoice!.paymentMethod ?? 'N/A';
    final subtotal = _invoice!.subtotal ?? 0.0;
    final tax = _invoice!.tax ?? 0.0;
    final total = _invoice!.total ?? 0.0;
    final taxType = _invoice!.taxType;
    final cgstAmount = _invoice!.cgstAmount ?? 0.0;
    final sgstAmount = _invoice!.sgstAmount ?? 0.0;
    final igstAmount = _invoice!.igstAmount ?? 0.0;
    final totalSavings = _invoice!.totalSavings ?? 0.0;
    final items = _invoice!.items ?? [];
    final totalDiscount = _calculateTotalDiscount(items);

    // Calculate total MRP from items
    final totalMrp = items.fold(0.0, (sum, item) {
      final mrp = item.mrp ?? item.rate ?? 0.0;
      final quantity = (item.quantity ?? 0).toDouble();
      return sum + (mrp * quantity);
    });

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(32),
        build: (context) => [
          // Company Header with Logo
          pw.Container(
            padding: pw.EdgeInsets.only(bottom: 16),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey400, width: 2),
              ),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Logo
                if (logo != null)
                  pw.Container(
                    width: 80,
                    height: 80,
                    margin: pw.EdgeInsets.only(right: 16),
                    child: pw.Image(logo, fit: pw.BoxFit.contain),
                  ),
                // Company Details
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        storeName.toUpperCase(),
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blue900,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      if (storeAddress != null && storeAddress.isNotEmpty)
                        pw.Text(
                          storeAddress,
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      pw.SizedBox(height: 2),
                      if (storePhone != null && storePhone.isNotEmpty)
                        pw.Text(
                          'Phone: $storePhone',
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      if (storeEmail != null && storeEmail.isNotEmpty)
                        pw.Text(
                          'Email: $storeEmail',
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      if (storeGstin != null && storeGstin.isNotEmpty)
                        pw.Text(
                          'GSTIN: $storeGstin',
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.grey800,
                          ),
                        ),
                    ],
                  ),
                ),
                // Invoice Title
                pw.Container(
                  padding: pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.blue900,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    'TAX INVOICE',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Invoice Details & Customer Info
          pw.Container(
            padding: pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'INVOICE DETAILS',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'Invoice No: $billNo',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Date: $billDate',
                      style: pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Payment: $paymentMethod',
                      style: pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'BILL TO',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      (customerName?.isNotEmpty ?? false)
                          ? customerName!
                          : 'Walk-In Customer',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Items Table
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400),
            columnWidths: {
              0: pw.FlexColumnWidth(0.6),
              1: pw.FlexColumnWidth(2.5),
              2: pw.FlexColumnWidth(0.8),
              3: pw.FlexColumnWidth(1.2),
              4: pw.FlexColumnWidth(1.2),
              5: pw.FlexColumnWidth(1.0),
              6: pw.FlexColumnWidth(1.0),
              7: pw.FlexColumnWidth(1.4),
            },
            children: [
              // Header Row
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColors.blue900),
                children: [
                  _buildTableCell(
                    '#',
                    isHeader: true,
                    headerColor: PdfColors.white,
                  ),
                  _buildTableCell(
                    'Item',
                    isHeader: true,
                    headerColor: PdfColors.white,
                  ),
                  _buildTableCell(
                    'Qty',
                    isHeader: true,
                    headerColor: PdfColors.white,
                  ),
                  _buildTableCell(
                    'MRP',
                    isHeader: true,
                    headerColor: PdfColors.white,
                  ),
                  _buildTableCell(
                    'Rate',
                    isHeader: true,
                    headerColor: PdfColors.white,
                  ),
                  _buildTableCell(
                    'Disc',
                    isHeader: true,
                    headerColor: PdfColors.white,
                  ),
                  _buildTableCell(
                    'Tax',
                    isHeader: true,
                    headerColor: PdfColors.white,
                  ),
                  _buildTableCell(
                    'Amount',
                    isHeader: true,
                    headerColor: PdfColors.white,
                  ),
                ],
              ),
              // Data Rows
              ...items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final itemName = item.itemName ?? 'Unknown Item';
                final quantity = item.quantity ?? 0;
                final mrp = item.mrp ?? item.rate ?? 0.0;
                final rate = item.rate ?? 0.0;
                final discountPercent = item.discountPercent ?? 0.0;
                final itemTax = item.tax ?? 0.0;
                final amount = item.amount ?? 0.0;

                final hasDiscountPercent = item.discountPercent != null;

                return pw.TableRow(
                  children: [
                    _buildTableCell('${index + 1}'),
                    _buildTableCell(itemName),
                    _buildTableCell('$quantity'),
                    _buildTableCell('${mrp.toStringAsFixed(2)}'),
                    _buildTableCell('${rate.toStringAsFixed(2)}'),
                    _buildTableCell(
                      hasDiscountPercent
                          ? '${discountPercent.toStringAsFixed(discountPercent % 1 == 0 ? 0 : 2)}%'
                          : '-',
                    ),
                    _buildTableCell('${itemTax.toStringAsFixed(2)}'),
                    _buildTableCell('${amount.toStringAsFixed(2)}'),
                  ],
                );
              }).toList(),
            ],
          ),
          pw.SizedBox(height: 20),

          // Summary
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 250,
              child: pw.Column(
                children: [
                  pw.Divider(),
                  _buildSummaryRowPdf(
                    'Total MRP:',
                    '${totalMrp.toStringAsFixed(2)}',
                  ),
                  _buildSummaryRowPdf(
                    'Subtotal:',
                    '${subtotal.toStringAsFixed(2)}',
                  ),
                  if (totalDiscount > 0)
                    _buildSummaryRowPdf(
                      'Discount:',
                      '-${totalDiscount.toStringAsFixed(2)}',
                    ),
                  // Show tax breakdown based on tax type
                  if (taxType == 'GST') ...[
                    _buildSummaryRowPdf(
                      'CGST:',
                      '${cgstAmount.toStringAsFixed(2)}',
                    ),
                    _buildSummaryRowPdf(
                      'SGST:',
                      '${sgstAmount.toStringAsFixed(2)}',
                    ),
                  ] else if (taxType == 'IGST') ...[
                    _buildSummaryRowPdf(
                      'IGST:',
                      '${igstAmount.toStringAsFixed(2)}',
                    ),
                  ] else ...[
                    _buildSummaryRowPdf('Tax:', '${tax.toStringAsFixed(2)}'),
                  ],
                  pw.Divider(thickness: 2),
                  _buildSummaryRowPdf(
                    'TOTAL:',
                    'Rs. ${total.toStringAsFixed(2)}',
                    isBold: true,
                    isTotal: true,
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 30),

          // Footer
          pw.Container(
            padding: pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: PdfColors.grey400)),
            ),
            child: pw.Column(
              children: [
                pw.Text(
                  'Thank you for your business!',
                  style: pw.TextStyle(
                    fontStyle: pw.FontStyle.italic,
                    fontSize: 12,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'This is a computer generated invoice.',
                  style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return pdf;
  }

  pw.Widget _buildTableCell(
    String text, {
    bool isHeader = false,
    PdfColor? headerColor,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontSize: isHeader ? 10 : 9,
          color: headerColor ?? PdfColors.black,
        ),
      ),
    );
  }

  pw.Widget _buildSummaryRowPdf(
    String label,
    String value, {
    bool isBold = false,
    bool isTotal = false,
  }) {
    return pw.Container(
      padding: pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: isTotal
          ? pw.BoxDecoration(
              color: PdfColors.blue900,
              borderRadius: pw.BorderRadius.circular(2),
            )
          : null,
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontSize: isTotal ? 12 : 10,
              color: isTotal ? PdfColors.white : PdfColors.black,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontSize: isTotal ? 12 : 10,
              color: isTotal ? PdfColors.white : PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printInvoice() async {
    if (_invoice == null) return;

    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    if (isTablet) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width * 0.15,
            vertical: 40,
          ),
          child: _buildPrintOptionsSheet(),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) => _buildPrintOptionsSheet(),
      );
    }
  }

  Widget _buildPrintOptionsSheet() {
    return StatefulBuilder(
      builder: (context, setSheetState) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              AppText(
                text: 'Print Options',
                style: appTextStyle(
                  18,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
              const SizedBox(height: 16),
              // Regional Language Toggle
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _useRegionalLanguage
                      ? AppColors.primaryBlueColor.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _useRegionalLanguage
                        ? AppColors.primaryBlueColor
                        : Colors.grey.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.translate,
                      color: _useRegionalLanguage
                          ? AppColors.primaryBlueColor
                          : AppColors.mediumGrey,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: 'Regional Language',
                            style: appTextStyle(
                              14,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                          ),
                          AppText(
                            text: 'Print item names in regional language',
                            style: appTextStyle(
                              11,
                              FontWeight.w400,
                              AppColors.mediumGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _useRegionalLanguage,
                      onChanged: (value) {
                        setSheetState(() {
                          _useRegionalLanguage = value;
                        });
                        setState(() {
                          _useRegionalLanguage = value;
                        });
                      },
                      activeColor: AppColors.primaryBlueColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Thermal Preview Option - only show if receiptPreview is enabled
              if (_showReceiptPreview) ...[
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.visibility_outlined,
                      color: Colors.orange,
                    ),
                  ),
                  title: AppText(
                    text: 'Preview Thermal Receipt',
                    style: appTextStyle(
                      16,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  subtitle: AppText(
                    text: 'View the actual print layout',
                    style: appTextStyle(
                      12,
                      FontWeight.w400,
                      AppColors.mediumGrey,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(context);
                    _previewThermalReceipt();
                  },
                ),
                const Divider(),
              ],
              // Thermal Receipt Option
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.receipt_long,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
                title: AppText(
                  text: 'Thermal Receipt',
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                subtitle: AppText(
                  text: 'Print using Bluetooth thermal printer',
                  style: appTextStyle(
                    12,
                    FontWeight.w400,
                    AppColors.mediumGrey,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  _printThermalReceipt();
                },
              ),
              const Divider(),
              // PDF Print Option
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.picture_as_pdf, color: Colors.green),
                ),
                title: AppText(
                  text: 'PDF Invoice',
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                subtitle: AppText(
                  text: 'Print A4 size PDF document',
                  style: appTextStyle(
                    12,
                    FontWeight.w400,
                    AppColors.mediumGrey,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  _printPdfInvoice();
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Future<void> _printPdfInvoice() async {
    if (_invoice == null) return;

    try {
      final pdf = await _generatePdfDocument();
      await Printing.layoutPdf(onLayout: (format) async => pdf.save());
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error generating PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _printThermalReceipt() async {
    if (_invoice == null) return;

    // Check if any printer is available (Bluetooth or IP)
    if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
      _showPrinterNotConnectedDialog();
      return;
    }

    // Get customized template with saved settings
    final template = await _getCustomizedTemplate();

    // Convert invoice to receipt data
    final receiptData = _convertToReceiptData();

    // Show loading
    _showLoadingDialog('Printing receipt...');

    try {
      final result = await _thermalPrintService.printReceiptSmart(
        receiptData: receiptData,
        template: template,
      );

      // Hide loading
      if (mounted) Navigator.of(context).pop();

      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 10),
                Text(result.message ?? 'Receipt printed successfully'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message ?? 'Print failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Print error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _previewThermalReceipt() async {
    if (_invoice == null) return;

    _showLoadingDialog('Loading preview...');

    try {
      final template = await _getCustomizedTemplate();
      final receiptData = _convertToReceiptData();
      final preview = _thermalPrintService.generatePreview(
        receiptData: receiptData,
        template: template,
      );

      if (mounted) Navigator.of(context).pop();

      _showThermalPreviewDialog(preview);
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Preview error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showThermalPreviewDialog(ThermalReceiptPreview preview) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: screenHeight * 0.85,
            maxWidth: screenWidth * 0.95,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppText(
                      text: 'Thermal Receipt Preview',
                      style: appTextStyle(
                        16,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(Icons.close, size: 24),
                    ),
                  ],
                ),
              ),

              // Receipt Area
              Flexible(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Logo
                          if (preview.showLogo && preview.logoPath != null) ...[
                            _buildLogoPreview(preview.logoPath!),
                            const SizedBox(height: 12),
                          ],

                          // Receipt Body - fixed width for proper column alignment
                          SizedBox(
                            // 80mm paper = 48 chars, 58mm = 32 chars
                            // Using ~6.8 pixels per char for Courier 11pt
                            width: preview.paperSize == ReceiptPaperSize.mm80
                                ? 330.0
                                : 220.0,
                            child: Text(
                              preview.bodyText,
                              textAlign: TextAlign.left,
                              style: const TextStyle(
                                fontFamily: 'Courier',
                                fontSize: 11,
                                height: 1.35,
                                color: Colors.black87,
                              ),
                            ),
                          ),

                          // Grand Total - bold, same size as other text
                          if (preview.grandTotalText.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                preview.grandTotalText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Courier',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  height: 1.35,
                                  color: Colors.black,
                                ),
                              ),
                            ),

                          // Barcode - constrained to receipt width
                          if (preview.showBarcode &&
                              preview.barcodeData != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: SizedBox(
                                width:
                                    preview.paperSize == ReceiptPaperSize.mm80
                                    ? 300.0
                                    : 190.0,
                                child: BarcodeWidget(
                                  barcode: Barcode.code128(),
                                  data: preview.barcodeData!,
                                  height: 55,
                                  drawText: false,
                                ),
                              ),
                            ),

                          // QR Code
                          if (preview.showQrCode && preview.qrCodeData != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    QrImageView(
                                      data: preview.qrCodeData!,
                                      size: 110,
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Scan for UPI Payment',
                                      style: TextStyle(
                                        fontFamily: 'Courier',
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // Footer - same width as body
                          if (preview.footerText.isNotEmpty)
                            SizedBox(
                              width: preview.paperSize == ReceiptPaperSize.mm80
                                  ? 330.0
                                  : 220.0,
                              child: Text(
                                preview.footerText,
                                textAlign: TextAlign.left,
                                style: const TextStyle(
                                  fontFamily: 'Courier',
                                  fontSize: 11,
                                  height: 1.35,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Close Button
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: AppText(
                      text: 'Close',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.whiteColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoPreview(String logoPath) {
    if (logoPath.startsWith('http://') || logoPath.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: logoPath,
        height: 60,
        fit: BoxFit.contain,
        errorWidget: (_, __, ___) => const SizedBox.shrink(),
      );
    }

    if (logoPath.startsWith('assets/')) {
      return Image.asset(logoPath, height: 60, fit: BoxFit.contain);
    }

    final file = File(logoPath);
    if (file.existsSync()) {
      return Image.file(file, height: 60, fit: BoxFit.contain);
    }

    return const SizedBox.shrink();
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
              style: appTextStyle(
                18,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: 'Please connect a thermal printer first.',
              style: appTextStyle(
                14,
                FontWeight.w400,
                AppColors.primaryTextColor,
              ),
            ),
            const SizedBox(height: 16),
            AppText(
              text:
                  'Go to Settings → Printer Configuration to set up your printer.',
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
              style: appTextStyle(
                14,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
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
      showTaxBreakdown:
          apiSettings.showTaxBreakdown ?? template.showTaxBreakdown,
      showAmountInWords:
          apiSettings.showAmountInWords ?? template.showAmountInWords,
      showCashReceived:
          apiSettings.showCashReceived ?? template.showCashReceived,
      showBalanceGiven:
          apiSettings.showBalanceGiven ?? template.showBalanceGiven,
      itemConfig: updatedItemConfig,
      footer: template.footer.copyWith(
        showThankYouMessage:
            footer?.showThankYouMessage ?? template.footer.showThankYouMessage,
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

  ReceiptData _convertToReceiptData() {
    final items = _invoice!.items ?? [];
    final billNo = _invoice!.billNo ?? 'N/A';
    final customerName = _invoice!.customerName?.trim();
    final paymentMethod = _invoice!.paymentMethod ?? 'Cash';
    final subtotal = _invoice!.subtotal ?? 0.0;
    final tax = _invoice!.tax ?? 0.0;
    final total = _invoice!.total ?? 0.0;
    final taxType = _invoice!.taxType;
    final cgstAmount = _invoice!.cgstAmount ?? 0.0;
    final sgstAmount = _invoice!.sgstAmount ?? 0.0;
    final igstAmount = _invoice!.igstAmount ?? 0.0;
    final totalSavings = _invoice!.totalSavings ?? 0.0;
    final invoiceDiscountAmount = _invoice!.discount ?? 0.0;
    final invoiceDiscountPercent = _invoice!.invoiceDiscountPercent ?? 0.0;

    // Calculate total MRP
    final totalMrp = items.fold(0.0, (sum, item) {
      final mrp = item.mrp ?? item.rate ?? 0.0;
      final quantity = (item.quantity ?? 0).toDouble();
      return sum + (mrp * quantity);
    });

    // Calculate total discount
    final discountAmount = _calculateTotalDiscount(items);

    // Convert items
    final receiptItems = items.map((item) {
      final mrp = item.mrp ?? item.rate ?? 0.0;
      final rate = item.rate ?? 0.0;
      final qty = item.quantity ?? 0;
      final savings = (mrp - rate) * qty;

      // Use regional name if enabled and available, otherwise use item name
      String baseItemName =
          (_useRegionalLanguage &&
              item.regionalName != null &&
              item.regionalName!.isNotEmpty)
          ? item.regionalName!
          : (item.itemName ?? 'Unknown Item');

      // Append variant name if available
      final variantName = item.variantName;
      final itemName = (variantName != null && variantName.isNotEmpty)
          ? '$baseItemName ($variantName)'
          : baseItemName;

      return ReceiptItemData(
        name: itemName,
        hsnCode: item.hsnCode,
        quantity: qty,
        mrp: mrp,
        rate: rate,
        amount: item.amount ?? 0.0,
        discountPercent: item.discountPercent ?? 0.0,
        discountAmount: item.discount ?? 0.0,
        taxPercent: item.taxPercent ?? 0.0,
        taxAmount: item.tax ?? 0.0,
        savings: savings > 0 ? savings : 0.0,
        serialNumbers: item.serialNumbers,
      );
    }).toList();

    // Convert split payments if applicable
    List<ReceiptPaymentDetail>? splitPayments;
    if (paymentMethod == 'Split Payment' && _invoice!.paymentDetails != null) {
      splitPayments = _invoice!.paymentDetails!.map((pd) {
        return ReceiptPaymentDetail(
          method: pd.paymentMethod ?? 'Unknown',
          amount: pd.amount ?? 0.0,
        );
      }).toList();
    }

    // Generate invoice date
    DateTime invoiceDate;
    try {
      invoiceDate = DateTime.parse(
        _invoice!.billDates ?? DateTime.now().toIso8601String(),
      );
    } catch (e) {
      invoiceDate = DateTime.now();
    }

    // Store details from invoice response (preferred)
    final invoiceStore = _invoice?.storeDetails;

    // Build full address from branch details (address, city, state, pincode)
    String? fullAddress;
    if (_branchDetails != null) {
      final parts = <String>[];
      if (_branchDetails!.address != null &&
          _branchDetails!.address!.isNotEmpty) {
        parts.add(_branchDetails!.address!);
      }
      if (_branchDetails!.city != null && _branchDetails!.city!.isNotEmpty) {
        parts.add(_branchDetails!.city!);
      }
      if (_branchDetails!.state != null && _branchDetails!.state!.isNotEmpty) {
        parts.add(_branchDetails!.state!);
      }
      if (_branchDetails!.pincode != null &&
          _branchDetails!.pincode!.isNotEmpty) {
        parts.add(_branchDetails!.pincode!);
      }
      fullAddress = parts.join(', ');
    }

    final storeName =
        invoiceStore?.storeName ?? _storeDetails?.storeName ?? 'Store';
    final storePhone = invoiceStore?.phone ?? _storeDetails?.phone;
    final storeEmail = invoiceStore?.email ?? _storeDetails?.email;
    final storeGstin = invoiceStore?.gstin ?? _storeDetails?.gstin;

    // QR data from invoice response if present
    final qrCodeData =
        _invoice?.qrCodeData ??
        'upi://pay?pa=store@upi&pn=${Uri.encodeComponent(storeName)}&am=${total.toStringAsFixed(2)}&tn=Invoice$billNo';

    // Barcode data from invoice response if present
    final barcodeData = _invoice?.barcodeData ?? billNo;

    final logoPath = _resolveLogoPath();

    return ReceiptData(
      storeName: storeName,
      storeAddress: fullAddress,
      storePhone: storePhone,
      storeEmail: storeEmail,
      gstNumber: storeGstin,
      logoPath: logoPath,
      invoiceNumber: billNo,
      invoiceDate: invoiceDate,
      customerName: customerName,
      items: receiptItems,
      subtotal: subtotal,
      totalMrp: totalMrp,
      totalSavings: totalSavings,
      discountAmount: discountAmount,
      invoiceDiscountAmount: invoiceDiscountAmount,
      invoiceDiscountPercent: invoiceDiscountPercent,
      taxAmount: tax,
      total: total,
      taxType: taxType,
      cgstAmount: cgstAmount,
      sgstAmount: sgstAmount,
      igstAmount: igstAmount,
      paymentMethod: paymentMethod,
      splitPayments: splitPayments,
      amountReceived: _getCashReceived(),
      changeAmount: _getBalanceGiven(),
      qrCodeData: qrCodeData,
      barcodeData: barcodeData,
      customMessage: 'Thank you for shopping with us!',
    );
  }

  String? _resolveLogoPath() {
    final invoiceLogo = _invoice?.storeDetails?.logo ?? _invoice?.logoPath;
    if (invoiceLogo != null && invoiceLogo.isNotEmpty) {
      if (invoiceLogo.startsWith('http://') ||
          invoiceLogo.startsWith('https://') ||
          invoiceLogo.startsWith('/')) {
        return invoiceLogo;
      }
      return '${ApiEndpoint.baseUrl}$invoiceLogo';
    }

    final storeLogo = _storeDetails?.logo;
    if (storeLogo != null && storeLogo.isNotEmpty) {
      if (storeLogo.startsWith('http://') || storeLogo.startsWith('https://') ||
          storeLogo.startsWith('/')) {
        return storeLogo;
      }
      if (storeLogo.startsWith('assets/')) {
        return storeLogo;
      }
      return '${ApiEndpoint.baseUrl}$storeLogo';
    }

    return null;
  }

  Future<void> _shareInvoice() async {
    if (_invoice == null) return;

    // Auto-fill with customer phone from invoice if available, otherwise clear
    if (_invoice?.customerPhone != null &&
        _invoice!.customerPhone!.isNotEmpty) {
      _sharePhoneController.text = _invoice!.customerPhone!;
    } else {
      _sharePhoneController.clear();
    }

    // Show share options dialog
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    if (isTablet) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width * 0.15,
            vertical: 40,
          ),
          child: _buildShareOptionsSheet(),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) => _buildShareOptionsSheet(),
      );
    }
  }

  Widget _buildShareOptionsSheet() {
    final customerName = _invoice?.customerName?.trim();
    final isWalkIn = customerName == null || customerName.isEmpty;

    return StatefulBuilder(
      builder: (context, setSheetState) {
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        return AnimatedPadding(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SingleChildScrollView(
            reverse: true,
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppText(
                    text: 'Share Invoice',
                    style: appTextStyle(
                      18,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppText(
                    text: isWalkIn
                        ? 'Share invoice with Walk-in Customer'
                        : 'Share invoice with $customerName',
                    style: appTextStyle(
                      13,
                      FontWeight.w400,
                      AppColors.mediumGrey,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Phone number input for walk-in customers
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.phone_outlined,
                          color: AppColors.mediumGrey,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _sharePhoneController,
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            autofocus: false,
                            decoration: InputDecoration(
                              hintText: 'Enter customer phone number',
                              hintStyle: appTextStyle(
                                14,
                                FontWeight.w400,
                                AppColors.hintTextColor,
                              ),
                              border: InputBorder.none,
                              counterText: '',
                            ),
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
                  const SizedBox(height: 16),

                  // Share Options
                  Row(
                    children: [
                      // WhatsApp
                      Expanded(
                        child: _buildShareOptionButton(
                          icon: Icons.chat,
                          label: 'WhatsApp',
                          color: const Color(0xFF25D366),
                          onTap: () {
                            final phone = _sharePhoneController.text.trim();
                            Navigator.pop(context);
                            _shareViaWhatsApp(phone);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      // SMS
                      Expanded(
                        child: _buildShareOptionButton(
                          icon: Icons.sms_outlined,
                          label: 'SMS',
                          color: Colors.blue,
                          onTap: () {
                            final phone = _sharePhoneController.text.trim();
                            Navigator.pop(context);
                            _shareViaSMS(phone);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Email
                      Expanded(
                        child: _buildShareOptionButton(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          color: Colors.red,
                          onTap: () {
                            Navigator.pop(context);
                            _shareViaEmail();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Share PDF with attachment
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf,
                        color: Colors.green,
                      ),
                    ),
                    title: AppText(
                      text: 'Share PDF Invoice',
                      style: appTextStyle(
                        15,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    subtitle: AppText(
                      text: 'Share invoice as PDF attachment',
                      style: appTextStyle(
                        12,
                        FontWeight.w400,
                        AppColors.mediumGrey,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.pop(context);
                      _shareAsPdf();
                    },
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShareOptionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            AppText(
              text: label,
              style: appTextStyle(12, FontWeight.w600, color),
            ),
          ],
        ),
      ),
    );
  }

  String _generateInvoiceMessage() {
    final billNo = _invoice!.billNo ?? 'N/A';
    final total = _invoice!.total ?? 0.0;
    final billDate = _formatDate(_invoice!.billDates);
    final storeName =
        _invoice?.storeDetails?.storeName ??
        _storeDetails?.storeName ??
        'Store';
    final items = _invoice!.items ?? [];

    final buffer = StringBuffer();
    buffer.writeln(storeName);
    buffer.writeln('Invoice #$billNo');
    buffer.writeln('Date: $billDate');
    buffer.writeln('');
    buffer.writeln('Items:');

    for (final item in items) {
      final name = item.itemName ?? 'Item';
      final qty = item.quantity ?? 0;
      final amount = item.amount ?? 0.0;
      buffer.writeln('$name x$qty - Rs.${amount.toStringAsFixed(2)}');
    }

    buffer.writeln('');
    buffer.writeln('Total: Rs.${total.toStringAsFixed(2)}');
    buffer.writeln('');
    buffer.writeln('Thank you for shopping with us!');

    return buffer.toString();
  }

  Future<File> _generatePdfFile() async {
    final pdf = await _generatePdfDocument();
    final bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final billNo = _invoice!.billNo ?? 'N/A';
    final file = File('${dir.path}/invoice_$billNo.pdf');
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> _shareViaWhatsApp(String phoneNumber) async {
    if (_invoice == null) return;

    // Validate phone number
    if (phoneNumber.isEmpty) {
      _showErrorSnackBar('Please enter a phone number');
      return;
    }

    // Ensure phone number has country code (default to India +91)
    String formattedPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (formattedPhone.length == 10) {
      formattedPhone = '91$formattedPhone';
    }

    try {
      _showLoadingDialog('Preparing WhatsApp share...');

      final billNo = _invoice!.billNo ?? '';
      final apiProvider = ApiProvider();

      // Call the WhatsApp share API
      final response = await apiProvider.get(
        '${ApiEndpoint.shareInvoiceWhatsApp}$billNo/whatsapp/$formattedPhone',
        requiresAuth: true,
      );

      if (mounted) Navigator.of(context).pop();

      if (response != null) {
        final shareResponse = WhatsAppShareResponseModel.fromJson(response);

        if (shareResponse.whatsAppUrl != null &&
            shareResponse.whatsAppUrl!.isNotEmpty) {
          // Open WhatsApp directly with the pre-formatted message
          final uri = Uri.parse(shareResponse.whatsAppUrl!);

          // Try to launch without canLaunchUrl check (it gives false negatives on some devices)
          try {
            final launched = await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );

            if (!launched) {
              // If launch returns false, try alternative WhatsApp URL format
              await _tryAlternativeWhatsAppLaunch(formattedPhone);
            }
          } catch (launchError) {
            // If direct launch fails, try alternative methods
            await _tryAlternativeWhatsAppLaunch(formattedPhone);
          }
        } else {
          _showErrorSnackBar('Invalid response from server');
        }
      } else {
        _showErrorSnackBar('Could not generate share link');
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Could not share invoice: ${e.toString()}');
    }
  }

  /// Try alternative methods to launch WhatsApp when direct launch fails
  Future<void> _tryAlternativeWhatsAppLaunch(String phoneNumber) async {
    final message = _generateInvoiceMessage();
    final encodedMessage = Uri.encodeComponent(message);

    // Try different WhatsApp URL formats
    final urlFormats = [
      // WhatsApp API format (works on most devices)
      'https://wa.me/$phoneNumber?text=$encodedMessage',
      // Direct WhatsApp scheme
      'whatsapp://send?phone=$phoneNumber&text=$encodedMessage',
      // WhatsApp Business
      'https://api.whatsapp.com/send?phone=$phoneNumber&text=$encodedMessage',
    ];

    for (final urlString in urlFormats) {
      try {
        final uri = Uri.parse(urlString);
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return; // Success, exit
      } catch (_) {
        // Try next format
        continue;
      }
    }

    // If all WhatsApp methods fail, fallback to general share
    _showErrorSnackBar('WhatsApp not available. Using general share...');
    await Future.delayed(const Duration(milliseconds: 500));
    await Share.share(message, subject: 'Invoice #${_invoice?.billNo ?? ""}');
  }

  Future<void> _shareViaSMS(String phoneNumber) async {
    final message = _generateInvoiceMessage();

    try {
      // Use Uri constructor for better handling
      final Uri smsUri;
      if (phoneNumber.isNotEmpty) {
        if (Platform.isIOS) {
          smsUri = Uri(
            scheme: 'sms',
            path: phoneNumber,
            queryParameters: {'body': message},
          );
        } else {
          // Android - use smsto: scheme for reliable body delivery
          smsUri = Uri.parse(
            'smsto:$phoneNumber?body=${Uri.encodeComponent(message)}',
          );
        }
      } else {
        smsUri = Uri.parse(
          '${Platform.isAndroid ? "smsto" : "sms"}:?body=${Uri.encodeComponent(message)}',
        );
      }

      final launched = await launchUrl(
        smsUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await Share.share(message, subject: 'Invoice');
      }
    } catch (e) {
      // If SMS fails, fallback to share
      await Share.share(message, subject: 'Invoice');
    }
  }

  Future<void> _shareViaEmail() async {
    if (_invoice == null) return;

    try {
      _showLoadingDialog('Generating PDF...');

      final file = await _generatePdfFile();
      final billNo = _invoice!.billNo ?? 'N/A';
      final storeName =
          _invoice?.storeDetails?.storeName ??
          _storeDetails?.storeName ??
          'Store';

      if (mounted) Navigator.of(context).pop();

      // Share PDF via Email
      final box = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Invoice #$billNo from $storeName',
        text: 'Please find the invoice attached.',
        sharePositionOrigin: box != null
            ? box.localToGlobal(Offset.zero) & box.size
            : Rect.zero,
      );
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      _showErrorSnackBar('Could not share invoice');
    }
  }

  Future<void> _shareAsPdf() async {
    if (_invoice == null) return;

    try {
      _showLoadingDialog('Generating PDF...');

      final file = await _generatePdfFile();
      final billNo = _invoice!.billNo ?? 'N/A';

      if (mounted) Navigator.of(context).pop(); // Dismiss loading

      // Share the file
      final box2 = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Invoice #$billNo',
        text: 'Please find the invoice attached.',
        sharePositionOrigin: box2 != null
            ? box2.localToGlobal(Offset.zero) & box2.size
            : Rect.zero,
      );
    } catch (e) {
      if (mounted) Navigator.of(context).pop(); // Dismiss loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing invoice: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 10),
            Text(message),
          ],
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) {
      return 'N/A';
    }
    try {
      final date = DateTime.parse(dateString);
      return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
    } catch (e) {
      return dateString;
    }
  }

  IconData _getPaymentIcon(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return Icons.payments_outlined;
      case 'card':
        return Icons.credit_card;
      case 'upi':
        return Icons.phone_android;
      case 'commercial card':
        return Icons.credit_score;
      default:
        return Icons.payment;
    }
  }
}
