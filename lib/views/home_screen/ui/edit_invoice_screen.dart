import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart' as db;
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_invoice_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/home_screen/controller/edit_invoice_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/pos_sales_screen.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/sale_invoice_screen.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/widgets/pos_cart_items_widget.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/kot_screens/model/kot_printer_list_response_model.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/printer_configuration_screen/ui/printer_configuration_screen.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../utils/app_colors.dart';
import '../../../utils/app_text.dart';
import '../../../utils/app_text_styles.dart';
import '../../../widgets/custom_app_bar.dart';

class EditInvoiceScreen extends StatefulWidget {
  final String invoiceId; // This is the billNo
  final bool isKotModule;

  const EditInvoiceScreen({
    super.key,
    required this.invoiceId,
    this.isKotModule = false,
  });

  @override
  State<EditInvoiceScreen> createState() => _EditInvoiceScreenState();
}

class _EditInvoiceScreenState extends State<EditInvoiceScreen> {
  final TextEditingController _cashReceivedController = TextEditingController();
  final TextEditingController _invoiceDiscountController =
      TextEditingController();
  final ThermalPrintService _thermalPrintService = ThermalPrintService();
  GetStoreDetails? _storeDetails;
  PosSaleController? _posSaleController;

  // KOT printer state
  List<KotPrinterListResponseModel> _kotCashPrinters = [];
  bool _kotBluetoothEnabled = false;

  @override
  void initState() {
    super.initState();
    _thermalPrintService.init();
    _fetchStoreDetails();
    if (widget.isKotModule) _loadKotPrinters();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final editController = Provider.of<EditInvoiceController>(
        context,
        listen: false,
      );
      final posSaleController = Provider.of<PosSaleController>(
        context,
        listen: false,
      );
      _posSaleController = posSaleController;

      // Fetch invoice details
      final invoice = await editController.fetchInvoiceDetails(
        context: context,
        invoiceId: widget.invoiceId,
      );

      if (invoice != null) {
        // Clear existing cart and populate from invoice
        posSaleController.clearCart();

        // Initialize billing state from invoice
        posSaleController.initBillingState(
          customerId: invoice.customerId,
          isWalkIn: invoice.customerId == null,
          branchId: invoice.branchId,
        );

        // Populate cart with invoice items
        if (invoice.items != null && invoice.items!.isNotEmpty) {
          posSaleController.populateCartForEdit(invoice.items!);
        } else {
          // Ensure UI rebuilds even if no items, so customer field updates
          posSaleController.notifyListeners();
        }

        // Set tax type from invoice
        posSaleController.setTaxType(invoice.taxType ?? 'GST');

        // Set payment method from invoice
        final paymentMethod = (invoice.paymentMethod ?? 'Cash').trim();
        posSaleController.setSelectedPaymentMethod(paymentMethod);

        // Set invoice discount
        final discountPercent = invoice.invoiceDiscountPercent ?? 0.0;
        posSaleController.setInvoiceDiscountPercent(discountPercent);
        if (discountPercent > 0) {
          _invoiceDiscountController.text =
              discountPercent.toStringAsFixed(0);
        }

        // Set cash received
        final cashGiven = invoice.cashGiven ?? 0.0;
        if (cashGiven > 0) {
          posSaleController.setCashReceived(cashGiven);
          _cashReceivedController.text = cashGiven.toStringAsFixed(0);
        }

        // Set split payments
        if (paymentMethod == 'Split Payment' &&
            invoice.paymentDetails != null) {
          final splits = invoice.paymentDetails!
              .map((pd) => {
                    'paymentMethod': pd.paymentMethod ?? 'Cash',
                    'amount': pd.amount ?? 0.0,
                  })
              .toList();
          posSaleController.setSplitPayments(splits);
        }

        // Fetch permissions
        posSaleController.fetchPermissions(context: context);

        // Fetch payment services
        final paymentServicesController =
            Provider.of<PaymentServicesController>(
          context,
          listen: false,
        );
        paymentServicesController.fetchPaymentServices(
          context: context,
          branchId: posSaleController.branchId,
        );

        // Fetch general settings
        final generalSettingsController =
            Provider.of<GeneralSettingsController>(
          context,
          listen: false,
        );
        generalSettingsController.fetchGeneralSettings(context: context);
      }
    });
  }

  @override
  void dispose() {
    // Defer clearCart to after the framework finishes disposing,
    // since clearCart() calls notifyListeners() which is not allowed
    // while the widget tree is locked during dispose.
    final controller = _posSaleController;
    if (controller != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.clearCart();
      });
    }
    _cashReceivedController.dispose();
    _invoiceDiscountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    final isTablet = size.shortestSide > 600;
    final isLandscape = width > height;

    return Consumer2<PosSaleController, EditInvoiceController>(
      builder: (context, controller, editController, child) {
        // Calculate totals from PosSaleController
        final subtotal = controller.subtotalAmount;
        final taxAmount = controller.totalTax;
        final total = controller.totalAmount;
        final discount = controller.totalDiscount;

        return Scaffold(
          appBar: CustomAppBar(
            title: "Edit Invoice",
            centerTitle: true,
            callback: () {
              controller.clearCart();
              Navigator.pop(context);
            },
            actions: [
              IconButton(
                icon: const Icon(Icons.print, color: AppColors.primaryBlueColor),
                onPressed: _printThermalReceipt,
                tooltip: 'Print Receipt',
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomBar(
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
                ? _buildTabletLandscapeBody(controller, isTablet, width, height)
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
                              canManageDiscount: widget.isKotModule ? false : controller.canManageDiscount(),
                              branchId: controller.branchId,
                              branchNegativeStockEntry:
                                  branchNegativeStockEntry,
                              initialCustomerId: controller.customerId,
                              onCustomerChanged: (customerId, isWalkIn) {
                                controller.setCustomerInfo(
                                  customerId,
                                  isWalkIn,
                                );
                              },
                              onAddMoreItems: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const PosSalesScreen(isFromEdit: true),
                                  ),
                                ).then((_) {
                                  if (mounted) {
                                    setState(() {});
                                  }
                                });
                              },
                              onDeleteLastItem: () {
                                _showDeleteInvoiceDialog(context);
                              },
                            );
                          },
                        ),

                        SizedBox(height: isTablet ? 20 : height * 0.02),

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
                              Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.all(8),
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
                                  SizedBox(width: 10),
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

  /// Tablet landscape: two-column layout — cart items left, settings/payment right
  Widget _buildTabletLandscapeBody(
    PosSaleController controller,
    bool isTablet,
    double width,
    double height,
  ) {
    final total = controller.totalAmount;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left column: Cart items
          Expanded(
            flex: 5,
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
                    canManageDiscount: widget.isKotModule ? false : controller.canManageDiscount(),
                    branchId: controller.branchId,
                    branchNegativeStockEntry: branchNegativeStockEntry,
                    initialCustomerId: controller.customerId,
                    onCustomerChanged: (customerId, isWalkIn) {
                      controller.setCustomerInfo(customerId, isWalkIn);
                    },
                    onAddMoreItems: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const PosSalesScreen(isFromEdit: true),
                        ),
                      ).then((_) {
                        if (mounted) setState(() {});
                      });
                    },
                    onDeleteLastItem: () {
                      _showDeleteInvoiceDialog(context);
                    },
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 20),
          // Right column: Tax, Discount, Payment
          Expanded(
            flex: 4,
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
                      controller, isTablet, width, height, _invoiceDiscountController,
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Payment Methods
                  _buildPaymentMethodsSection(controller, total, isTablet, width, height),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tax type toggle widget for tablet landscape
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
          Icon(Icons.receipt_long_rounded, size: 20, color: AppColors.primaryBlueColor),
          const SizedBox(width: 10),
          Text('Tax:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primaryTextColor)),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(25)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => controller.setTaxType('GST'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: controller.taxType == 'GST' ? AppColors.primaryBlueColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: controller.taxType == 'GST'
                          ? [BoxShadow(color: AppColors.primaryBlueColor.withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2))]
                          : null,
                    ),
                    child: Text('GST', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: controller.taxType == 'GST' ? Colors.white : Colors.grey.shade600)),
                  ),
                ),
                GestureDetector(
                  onTap: () => controller.setTaxType('IGST'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: controller.taxType == 'IGST' ? AppColors.primaryBlueColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: controller.taxType == 'IGST'
                          ? [BoxShadow(color: AppColors.primaryBlueColor.withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2))]
                          : null,
                    ),
                    child: Text('IGST', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: controller.taxType == 'IGST' ? Colors.white : Colors.grey.shade600)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Payment methods section for tablet landscape
  Widget _buildPaymentMethodsSection(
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
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.payment_rounded, size: 18, color: Colors.green.shade600),
              ),
              const SizedBox(width: 10),
              AppText(text: 'Payment Method', style: appTextStyle(15, FontWeight.w600, AppColors.primaryTextColor)),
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
                        _buildPaymentChip(title: "Cash", icon: Icons.money_rounded, isSelected: paymentMethod == "Cash", onTap: () => controller.setSelectedPaymentMethod("Cash")),
                      if (paymentController.card)
                        _buildPaymentChip(title: "Card", icon: Icons.credit_card_rounded, isSelected: paymentMethod == "Card", onTap: () => controller.setSelectedPaymentMethod("Card")),
                      if (paymentController.upi)
                        _buildPaymentChip(title: "UPI", icon: Icons.qr_code_rounded, isSelected: paymentMethod == "UPI", onTap: () => controller.setSelectedPaymentMethod("UPI")),
                      if (paymentController.credit)
                        _buildPaymentChip(title: "Credit", icon: Icons.account_balance_wallet_rounded, isSelected: paymentMethod == "Credit", onTap: () => controller.setSelectedPaymentMethod("Credit")),
                      if (paymentController.split)
                        _buildPaymentChip(title: "Split", icon: Icons.call_split_rounded, isSelected: paymentMethod == "Split Payment", onTap: () {
                          controller.setSelectedPaymentMethod("Split Payment");
                          _showSplitPaymentDialog(total, controller);
                        }),
                    ],
                  ),
                  if (paymentMethod == "Cash") ...[
                    Consumer<GeneralSettingsController>(
                      builder: (context, generalSettingsController, child) {
                        final branchId = controller.branchId;
                        final settings = generalSettingsController.getGeneralSettings.isNotEmpty
                            ? generalSettingsController.getGeneralSettings.firstWhere(
                                (s) => s.branchId == branchId,
                                orElse: () => generalSettingsController.getGeneralSettings.first,
                              )
                            : null;
                        final showCashReceived = settings?.showCashReceived ?? false;
                        final showCashBalance = settings?.showCashBalance ?? false;
                        if (showCashReceived || showCashBalance) {
                          return Column(
                            children: [
                              const SizedBox(height: 16),
                              _buildCashReceivedSection(total, isTablet, width, height, controller, showCashReceived: showCashReceived, showCashBalance: showCashBalance),
                            ],
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                  if (paymentMethod == "Split Payment" && controller.splitPayments.isNotEmpty) ...[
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
              _buildDiscountChip('5%', 5.0, controller, textController),
              SizedBox(width: 6),
              _buildDiscountChip('10%', 10.0, controller, textController),
              SizedBox(width: 6),
              _buildDiscountChip('15%', 15.0, controller, textController),
            ],
          ),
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

  Widget _buildBottomBar(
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

          // Update Invoice Button
          Consumer<PosSaleController>(
            builder: (context, posSaleCtrl, child) {
              final hasEditPermission = posSaleCtrl.canEditInvoice();
              return GestureDetector(
            onTap: () async {
              final editController = Provider.of<EditInvoiceController>(
                context,
                listen: false,
              );
              final posSaleController = Provider.of<PosSaleController>(
                context,
                listen: false,
              );

              // Validate edit invoice permission
              if (!posSaleController.canEditInvoice()) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'You do not have permission to edit invoices',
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

              // Validate cart is not empty
              if (posSaleController.cart.isEmpty) {
                return;
              }

              // Validate customer selection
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

              // Validate split payment if selected
              if (posSaleController.selectedPaymentMethod == "Split Payment" &&
                  posSaleController.splitPayments.isEmpty) {
                return;
              }

              // Validate customer selection for Credit payment
              if (posSaleController.selectedPaymentMethod == "Credit" &&
                  (posSaleController.customerId == null ||
                      posSaleController.customerId == 0)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Please select a customer for Credit payment'),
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

              // Check general settings for cash validation
              final generalSettingsController =
                  Provider.of<GeneralSettingsController>(
                    context,
                    listen: false,
                  );
              final branchId = posSaleController.branchId;
              final settings =
                  generalSettingsController.getGeneralSettings.isNotEmpty
                  ? generalSettingsController.getGeneralSettings.firstWhere(
                      (s) => s.branchId == branchId,
                      orElse: () =>
                          generalSettingsController.getGeneralSettings.first,
                    )
                  : null;
              final showCashReceived = settings?.showCashReceived ?? false;

              // Validate cash received amount
              if (posSaleController.selectedPaymentMethod == "Cash" &&
                  showCashReceived &&
                  posSaleController.cashReceived <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Please enter the cash received amount'),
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

              // Validate cash received is sufficient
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

              final response = await editController.updateInvoice(
                context: context,
                cartItems: posSaleController.cart,
                taxType: posSaleController.taxType,
                paymentMethod: posSaleController.selectedPaymentMethod,
                splitPayments: posSaleController.splitPayments,
                subtotal: subtotal,
                tax: taxAmount,
                total: total,
                customerId: posSaleController.customerId,
                cashGiven:
                    posSaleController.selectedPaymentMethod == "Cash" &&
                        posSaleController.cashReceived > 0
                    ? posSaleController.cashReceived
                    : null,
                invoiceDiscountPercent:
                    posSaleController.invoiceDiscountPercent,
              );

              if (response != null && mounted) {
                log('Invoice updated: $response');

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

                // Clear cart after successful update
                posSaleController.clearCart();

                // Get bill number from invoice
                final billNo = response['billNo']?.toString() ??
                    editController.invoice?.billNo ??
                    widget.invoiceId;

                // Navigate to invoice screen
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SaleInvoiceScreen(
                      invoiceId: billNo,
                      cashReceived: cashReceivedAmount,
                      balanceGiven: balanceGivenAmount,
                      isFromEdit: true,
                    ),
                  ),
                );
              }
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                vertical: isTablet ? 16 : height * 0.018,
              ),
              decoration: BoxDecoration(
                color: hasEditPermission
                    ? AppColors.primaryBlueColor
                    : AppColors.mediumGrey,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasEditPermission
                      ? AppColors.primaryBlueColor
                      : AppColors.mediumGrey,
                  width: 2,
                ),
              ),
              child: Center(
                child: AppText(
                  text: "Update Invoice",
                  style: appTextStyle(
                    isTablet ? 16 : 15,
                    FontWeight.w700,
                    AppColors.whiteColor,
                  ),
                ),
              ),
            ),
          );
            },
          ),

          SizedBox(height: isTablet ? 12 : height * 0.015),
        ],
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

          // Quick Amount Buttons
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
    List<Map<String, dynamic>> tempPayments = List.from(
      posSaleController.splitPayments,
    );

    final paymentController = Provider.of<PaymentServicesController>(
      context,
      listen: false,
    );

    List<String> availableMethods = [];
    if (paymentController.cash) availableMethods.add("Cash");
    if (paymentController.card) availableMethods.add("Card");
    if (paymentController.upi) availableMethods.add("UPI");
    if (paymentController.credit) availableMethods.add("Credit");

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
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: availableMethods.map((method) {
                                  final isSelected = selectedMethod == method;
                                  return GestureDetector(
                                    onTap: () {
                                      setDialogState(() {
                                        selectedMethod = method;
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
                                        if (selectedMethod == "Credit" &&
                                            (posSaleController.customerId ==
                                                    null ||
                                                posSaleController.isWalkIn)) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Credit payment requires a customer to be selected',
                                              ),
                                              backgroundColor: Colors.red,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              margin: EdgeInsets.all(16),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                          );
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
                              SizedBox(height: 10),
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

  void _showDeleteInvoiceDialog(BuildContext context) {
    final posSaleController = Provider.of<PosSaleController>(
      context,
      listen: false,
    );
    if (!posSaleController.canEditInvoice()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('You do not have permission to delete invoices'),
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
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.red,
              size: 28,
            ),
            SizedBox(width: 10),
            Text(
              'Delete Invoice',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete this invoice? This action cannot be undone.',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.primaryTextColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.hintTextColor,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);

              final editController = Provider.of<EditInvoiceController>(
                context,
                listen: false,
              );
              final posSaleController = Provider.of<PosSaleController>(
                context,
                listen: false,
              );

              final deleted = await editController.deleteInvoice(
                context: context,
              );

              if (deleted && mounted) {
                posSaleController.clearCart();
                Navigator.pop(context, true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Delete',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== Store Details ====================

  Future<void> _fetchStoreDetails() async {
    // Check CompanySettingsController first (works online & offline)
    try {
      final controller = Provider.of<CompanySettingsController>(
        context,
        listen: false,
      );
      if (controller.getStoreDetails.isNotEmpty) {
        if (mounted) {
          setState(() {
            _storeDetails = controller.getStoreDetails.first;
          });
        }
        return;
      }
    } catch (_) {}

    // Fallback: load from local DB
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
  }

  // ==================== KOT Printer Helpers ====================

  Future<void> _loadKotPrinters() async {
    try {
      final btEnabled = await SecureStorage.getKotBluetoothEnabled();
      if (!mounted) return;
      final kotController = context.read<KotController>();
      final branchId = kotController.selectedBranchId;
      if (branchId != null && kotController.kotPrinterList.isEmpty) {
        await kotController.fetchKotPrinters(context: context, branchId: branchId);
      }
      if (mounted) {
        setState(() {
          _kotCashPrinters = kotController.kotPrinterList
              .where((p) => p.isActive == true && p.isCash == true)
              .toList();
          _kotBluetoothEnabled = btEnabled;
        });
      }
    } catch (e) {
      log('EditInvoice: Error loading KOT printers: $e');
    }
  }

  Future<void> _printViaKotPrinters(GetInvoiceResponseModel invoice) async {
    final hasCashIpPrinters = _kotCashPrinters.isNotEmpty;
    final hasBluetooth = _kotBluetoothEnabled;

    if (!hasCashIpPrinters && !hasBluetooth) {
      _showPrinterNotConnectedDialog();
      return;
    }

    try {
      final template = await _getCustomizedTemplate();
      final receiptData = await _convertToReceiptData(invoice);

      _showLoadingDialog('Printing receipt...');

      final List<String> errors = [];
      final List<String> successes = [];

      for (final printer in _kotCashPrinters) {
        final addressParts = (printer.address ?? '').split(':');
        final ip = addressParts.isNotEmpty ? addressParts[0] : '';
        final port = addressParts.length > 1
            ? (int.tryParse(addressParts[1]) ?? 9100)
            : 9100;
        if (ip.isEmpty) continue;
        try {
          final result = await _thermalPrintService.printReceiptToIP(
            ip: ip,
            port: port,
            receiptData: receiptData,
            template: template,
          );
          if (result.success) {
            successes.add(printer.name ?? ip);
          } else {
            errors.add('${printer.name ?? ip}: ${result.message}');
          }
        } catch (e) {
          errors.add('${printer.name ?? ip}: $e');
        }
      }

      if (hasBluetooth && _thermalPrintService.isConnected) {
        try {
          final result = await _thermalPrintService.printReceipt(
            receiptData: receiptData,
            template: template,
          );
          if (result.success) {
            successes.add('Bluetooth');
          } else {
            errors.add('Bluetooth: ${result.message}');
          }
        } catch (e) {
          errors.add('Bluetooth: $e');
        }
      }

      if (mounted) Navigator.of(context).pop(); // dismiss loading

      if (successes.isNotEmpty) {
        NotifySnackBar.show('Receipt printed successfully', SnackBarType.Success);
      } else if (errors.isNotEmpty) {
        NotifySnackBar.show('Print failed: ${errors.first}', SnackBarType.Fail);
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      NotifySnackBar.show('Print error: $e', SnackBarType.Fail);
    }
  }

  // ==================== Thermal Printing Methods ====================

  Future<void> _printThermalReceipt() async {
    final editController = Provider.of<EditInvoiceController>(
      context,
      listen: false,
    );
    final invoice = editController.invoice;
    if (invoice == null) {
      NotifySnackBar.show('Invoice data not loaded yet', SnackBarType.Fail);
      return;
    }

    if (widget.isKotModule) {
      await _printViaKotPrinters(invoice);
      return;
    }

    if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
      _showPrinterNotConnectedDialog();
      return;
    }

    try {
      final template = await _getCustomizedTemplate();
      final receiptData = await _convertToReceiptData(invoice);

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

  Future<ReceiptData> _convertToReceiptData(GetInvoiceResponseModel invoice) async {
    final items = invoice.items ?? [];
    final billNo = invoice.billNo ?? 'N/A';
    final customerName = invoice.customerName?.trim();
    final paymentMethod = invoice.paymentMethod ?? 'Cash';
    final subtotal = invoice.subtotal ?? 0.0;
    final tax = invoice.tax ?? 0.0;
    final total = invoice.total ?? 0.0;
    final taxType = invoice.taxType;
    final cgstAmount = invoice.cgstAmount ?? 0.0;
    final sgstAmount = invoice.sgstAmount ?? 0.0;
    final igstAmount = invoice.igstAmount ?? 0.0;
    final totalSavings = invoice.totalSavings ?? 0.0;
    final invoiceDiscountAmount = invoice.discount ?? 0.0;
    final invoiceDiscountPercent = invoice.invoiceDiscountPercent ?? 0.0;

    final totalMrp = items.fold(0.0, (sum, item) {
      final mrp = item.mrp ?? item.rate ?? 0.0;
      final quantity = (item.quantity ?? 0).toDouble();
      return sum + (mrp * quantity);
    });

    final discountAmount = items.fold(0.0, (sum, item) {
      final disc = item.discount ?? 0.0;
      final qty = (item.quantity ?? 0).toDouble();
      return sum + (disc * qty);
    });

    final receiptItems = items.map((item) {
      final mrp = item.mrp ?? item.rate ?? 0.0;
      final rate = item.rate ?? 0.0;
      final qty = item.quantity ?? 0;
      final savings = (mrp - rate) * qty;

      String itemName = item.itemName ?? 'Unknown Item';
      final variantName = item.variantName;
      if (variantName != null && variantName.isNotEmpty) {
        itemName = '$itemName ($variantName)';
      }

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
      );
    }).toList();

    List<ReceiptPaymentDetail>? splitPayments;
    if (paymentMethod == 'Split Payment' && invoice.paymentDetails != null) {
      splitPayments = invoice.paymentDetails!.map((pd) {
        return ReceiptPaymentDetail(
          method: pd.paymentMethod ?? 'Unknown',
          amount: pd.amount ?? 0.0,
        );
      }).toList();
    }

    DateTime invoiceDate;
    try {
      invoiceDate = DateTime.parse(
        invoice.billDates ?? DateTime.now().toIso8601String(),
      );
    } catch (e) {
      invoiceDate = DateTime.now();
    }

    final invoiceStore = invoice.storeDetails;
    final storeName = invoiceStore?.storeName ?? _storeDetails?.storeName ?? 'Store';
    final storePhone = invoiceStore?.phone ?? _storeDetails?.phone;
    final storeEmail = invoiceStore?.email ?? _storeDetails?.email;
    final storeGstin = invoiceStore?.gstin ?? _storeDetails?.gstin;

    // Build full address — prefer branch address (like POS), fall back to store address
    String? storeAddress;
    if (invoice.branchId != null) {
      try {
        final branch = await StoreDataDao(db.AppDatabase.instance).getBranch(invoice.branchId!);
        if (branch != null) {
          final parts = <String>[];
          if (branch.address != null && branch.address!.isNotEmpty) parts.add(branch.address!);
          if (branch.city != null && branch.city!.isNotEmpty) parts.add(branch.city!);
          if (branch.state != null && branch.state!.isNotEmpty) parts.add(branch.state!);
          if (branch.pincode != null && branch.pincode!.isNotEmpty) parts.add(branch.pincode!);
          if (parts.isNotEmpty) storeAddress = parts.join(', ');
        }
      } catch (_) {}
    }
    // Fallback to store address if branch address not found
    if (storeAddress == null) {
      final parts = <String>[];
      final addr = invoiceStore?.address ?? _storeDetails?.address;
      final city = invoiceStore?.city ?? _storeDetails?.city;
      final state = _storeDetails?.state;
      if (addr != null && addr.isNotEmpty) parts.add(addr);
      if (city != null && city.isNotEmpty) parts.add(city);
      if (state != null && state.isNotEmpty) parts.add(state);
      if (parts.isNotEmpty) storeAddress = parts.join(', ');
    }

    String? logoPath;
    final invoiceLogo = invoiceStore?.logo ?? invoice.logoPath;
    if (invoiceLogo != null && invoiceLogo.isNotEmpty) {
      if (invoiceLogo.startsWith('http')) {
        logoPath = invoiceLogo;
      } else if (invoiceLogo.startsWith('assets/')) {
        logoPath = invoiceLogo;
      } else {
        logoPath = invoiceLogo.startsWith('/')
            ? '${ApiEndpoint.baseUrl}$invoiceLogo'
            : '${ApiEndpoint.baseUrl}/$invoiceLogo';
      }
    } else if (_storeDetails?.logo != null && _storeDetails!.logo!.isNotEmpty) {
      final logo = _storeDetails!.logo!;
      if (logo.startsWith('http')) {
        logoPath = logo;
      } else if (logo.startsWith('assets/')) {
        logoPath = logo;
      } else {
        logoPath = logo.startsWith('/')
            ? '${ApiEndpoint.baseUrl}$logo'
            : '${ApiEndpoint.baseUrl}/$logo';
      }
    }

    final qrCodeData = invoice.qrCodeData ??
        'upi://pay?pa=store@upi&pn=${Uri.encodeComponent(storeName)}&am=${total.toStringAsFixed(2)}&tn=Invoice$billNo';
    final barcodeData = invoice.barcodeData ?? billNo;

    return ReceiptData(
      storeName: storeName,
      storeAddress: storeAddress,
      storePhone: storePhone,
      storeEmail: storeEmail,
      gstNumber: storeGstin,
      logoPath: logoPath,
      invoiceNumber: billNo,
      invoiceDate: invoiceDate,
      customerName: customerName,
      branchName: invoice.branchName,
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
      amountReceived: invoice.cashGiven ?? 0.0,
      changeAmount: invoice.balanceGiven ?? 0.0,
      qrCodeData: qrCodeData,
      barcodeData: barcodeData,
    );
  }
}
