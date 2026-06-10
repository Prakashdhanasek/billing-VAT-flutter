import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/helper/receipt_data_helper.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/views/generate_bill_screen/widgets/generate_cart_items.dart';
import 'package:accounting_flutter/views/generate_bill_screen/model/generated_bills_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_invoice_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/app_text_styles.dart';

class BillGenerateScreen extends StatefulWidget {
  const BillGenerateScreen({super.key});

  @override
  State<BillGenerateScreen> createState() => _BillGenerateScreenState();
}

class _BillGenerateScreenState extends State<BillGenerateScreen> {
  final TextEditingController _cashReceivedController = TextEditingController();
  final TextEditingController _invoiceDiscountController =
      TextEditingController();
  final ThermalPrintService _thermalPrintService = ThermalPrintService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializePaymentMethod();
    });
  }

  void _initializePaymentMethod() {
    final paymentController = Provider.of<PaymentServicesController>(
      context,
      listen: false,
    );
    final kotController = Provider.of<KotController>(context, listen: false);

    // Reset billing state for this bill
    kotController.initBillingState(branchId: kotController.selectedBranchId);

    // Fetch customers if not loaded
    final customerController = Provider.of<CustomerController>(
      context,
      listen: false,
    );
    if (customerController.allCustomers.isEmpty) {
      customerController.getCustomers(context: context);
    }

    // Restore customer from selected bill
    final bill = kotController.selectedGeneratedBill;
    if (bill != null && bill.customerId != null && bill.customerId != 0) {
      kotController.setSelectedCustomer(bill.customerId);
    }

    // Fetch payment services
    paymentController
        .fetchPaymentServices(
          context: context,
          branchId: kotController.selectedBranchId,
        )
        .then((_) {
          final hasCustomer = bill != null && bill.customerId != null && bill.customerId != 0;
          if (paymentController.cash) {
            kotController.setSelectedPaymentMethod("Cash");
          } else if (paymentController.card) {
            kotController.setSelectedPaymentMethod("Card");
          } else if (paymentController.upi) {
            kotController.setSelectedPaymentMethod("UPI");
          } else if (paymentController.credit && hasCustomer) {
            kotController.setSelectedPaymentMethod("Credit");
          } else if (paymentController.split) {
            kotController.setSelectedPaymentMethod("Split Payment");
          }
        });
  }

  @override
  void dispose() {
    _cashReceivedController.dispose();
    _invoiceDiscountController.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    final orientation = MediaQuery.of(context).orientation;
    final isTablet = width > 600;
    final isLandscape = orientation == Orientation.landscape;
    final isTabletLandscape = isTablet && isLandscape;

    return Consumer<KotController>(
      builder: (context, controller, child) {
        final bill = controller.selectedGeneratedBill;

        if (bill == null) {
          return Scaffold(
            appBar: CustomAppBar(title: "Generate Bill", centerTitle: true),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: isTablet ? 72 : 56,
                    color: AppColors.mediumGrey.withOpacity(0.4),
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'No bill selected',
                    style: appTextStyle(
                      isTablet ? 18 : 14,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final subtotal = bill.subtotal ?? 0.0;
        final taxAmount = bill.tax ?? 0.0;
        final originalTotal = bill.total ?? 0.0;
        final discountAmount =
            (originalTotal * controller.invoiceDiscountPercent) / 100;
        final total = originalTotal - discountAmount;

        // ── Tablet landscape: two-column side-by-side layout ────────────────
        if (isTabletLandscape) {
          return Scaffold(
            appBar: CustomAppBar(title: "Generate Bill", centerTitle: true),
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Left panel – order info + cart items ──────────────────
                Expanded(
                  flex: 55,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildOrderInfoSection(bill, width * 0.55, height),
                        const SizedBox(height: 16),
                        GenerateCartItemsWidget(bill: bill),
                        const SizedBox(height: 16),
                        if (controller.removedBillItems.isNotEmpty) ...[
                          _buildRemovedItemsSection(
                              controller, width * 0.55, height),
                          const SizedBox(height: 16),
                        ],
                        _buildTaxTypeSection(controller),
                        const SizedBox(height: 16),
                        _buildInvoiceDiscountSection(
                          controller,
                          originalTotal,
                          isTablet,
                          width * 0.55,
                          height,
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                // Divider
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.mediumGrey.withOpacity(0.2),
                ),

                // ── Right panel – payment + settle ────────────────────────
                Expanded(
                  flex: 45,
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: _buildPaymentMethodsSection(
                            controller,
                            bill,
                            total,
                            isTablet,
                            width * 0.45,
                            height,
                          ),
                        ),
                      ),
                      _buildBottomBar(
                        controller,
                        subtotal,
                        taxAmount,
                        total,
                        isTablet,
                        width * 0.45,
                        height,
                        inlineMode: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // ── Tablet portrait or mobile: single-column layout ───────────────
        final double hPad = isTablet ? 24 : width * 0.03;
        final double vPad = isTablet ? 20 : height * 0.02;
        final double gap = isTablet ? 20 : height * 0.02;

        return Scaffold(
          appBar: CustomAppBar(title: "Generate Bill", centerTitle: true),
          bottomNavigationBar: _buildBottomBar(
            controller,
            subtotal,
            taxAmount,
            total,
            isTablet,
            width,
            height,
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isTablet ? 760 : double.infinity,
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: vPad,
                    horizontal: hPad,
                  ),
                  child: Column(
                    children: [
                      // Order & Table Info
                      _buildOrderInfoSection(bill, width, height),
                      SizedBox(height: gap),

                      // Cart Items
                      GenerateCartItemsWidget(bill: bill),
                      SizedBox(height: gap),

                      // Removed Items Section
                      if (controller.removedBillItems.isNotEmpty) ...[
                        _buildRemovedItemsSection(controller, width, height),
                        SizedBox(height: gap),
                      ],

                      // Tax Type Section
                      _buildTaxTypeSection(controller),
                      SizedBox(height: gap),

                      // Invoice Discount Section
                      _buildInvoiceDiscountSection(
                        controller,
                        originalTotal,
                        isTablet,
                        width,
                        height,
                      ),
                      SizedBox(height: gap),

                      // Payment Methods Section
                      _buildPaymentMethodsSection(
                        controller,
                        bill,
                        total,
                        isTablet,
                        width,
                        height,
                      ),
                      SizedBox(height: gap),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ==================== ORDER & TABLE INFO ====================

  Widget _buildOrderInfoSection(
    GeneratedBill bill,
    double width,
    double height,
  ) {
    final isTablet = width > 600;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(isTablet ? 16 : 12),
        boxShadow: [
          BoxShadow(
            color: AppColors.mediumGrey.withAlpha(30),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 20 : width * 0.04,
        vertical: isTablet ? 16 : height * 0.012,
      ),
      child: Column(
        children: [
          // Order Type Row
          Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: isTablet ? 22 : 18,
                color: AppColors.primaryBlueColor,
              ),
              SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: "Order Type",
                    style: appTextStyle(
                      isTablet ? 12 : 10,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                  SizedBox(height: 2),
                  AppText(
                    text: bill.orderTypeName ?? '-',
                    style: appTextStyle(
                      isTablet ? 15 : 12,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 14 : 10,
                  vertical: isTablet ? 6 : 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: AppText(
                  text: bill.kotNo ?? '-',
                  style: appTextStyle(
                    isTablet ? 13 : 11,
                    FontWeight.w700,
                    AppColors.primaryBlueColor,
                  ),
                ),
              ),
            ],
          ),

          // Divider
          Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(
              height: 1,
              thickness: 1,
              color: AppColors.mediumGrey.withAlpha(30),
            ),
          ),

          // Table & Customer Row
          Row(
            children: [
              if (bill.tableNo != null && bill.tableNo!.isNotEmpty) ...[
                Icon(
                  Icons.grid_view_rounded,
                  size: isTablet ? 22 : 18,
                  color: AppColors.primaryBlueColor,
                ),
                SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: "Table",
                      style: appTextStyle(
                        isTablet ? 12 : 10,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    SizedBox(height: 2),
                    AppText(
                      text: bill.tableName ?? bill.tableNo!,
                      style: appTextStyle(
                        isTablet ? 15 : 12,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                const Spacer(),
              ],
              Icon(
                Icons.person_outline,
                size: isTablet ? 22 : 18,
                color: AppColors.primaryBlueColor,
              ),
              SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => _showCustomerSelectionDialog(bill),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: "Customer",
                            style: appTextStyle(
                              isTablet ? 12 : 10,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          SizedBox(height: 2),
                          AppText(
                            text: bill.customerName ?? 'Walk-in',
                            style: appTextStyle(
                              isTablet ? 15 : 12,
                              FontWeight.w700,
                              AppColors.primaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      SizedBox(width: 6),
                      Icon(
                        Icons.edit_outlined,
                        size: isTablet ? 17 : 14,
                        color: AppColors.primaryBlueColor,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Waiter info
          if (bill.waiterName != null && bill.waiterName!.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(
                height: 1,
                thickness: 1,
                color: AppColors.mediumGrey.withAlpha(30),
              ),
            ),
            Row(
              children: [
                Icon(
                  Icons.badge_outlined,
                  size: isTablet ? 22 : 18,
                  color: AppColors.primaryBlueColor,
                ),
                SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: "Waiter",
                      style: appTextStyle(
                        isTablet ? 12 : 10,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                    SizedBox(height: 2),
                    AppText(
                      text: bill.waiterName!,
                      style: appTextStyle(
                        isTablet ? 15 : 12,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ==================== CUSTOMER SELECTION DIALOG ====================

  void _showCustomerSelectionDialog(GeneratedBill bill) {
    final customerController = Provider.of<CustomerController>(
      context,
      listen: false,
    );
    final kotController = Provider.of<KotController>(context, listen: false);
    final searchController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final query = searchController.text.toLowerCase();
            final customers = query.isEmpty
                ? customerController.allCustomers
                : customerController.allCustomers.where((c) {
                    return (c.name ?? '').toLowerCase().contains(query);
                  }).toList();

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.person_search_rounded,
                    color: AppColors.primaryBlueColor,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  AppText(
                    text: 'Select Customer',
                    style: appTextStyle(
                      16,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.85,
                height: 350,
                child: Column(
                  children: [
                    // Walk-in button
                    GestureDetector(
                      onTap: () {
                        bill.customerId = null;
                        bill.customerName = null;
                        kotController.setWalkIn();
                        Navigator.pop(dialogContext);
                        setState(() {});
                      },
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        margin: EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: (bill.customerId == null)
                              ? AppColors.primaryBlueColor.withOpacity(0.1)
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: (bill.customerId == null)
                                ? AppColors.primaryBlueColor
                                : Colors.grey[300]!,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.directions_walk_rounded,
                              size: 18,
                              color: (bill.customerId == null)
                                  ? AppColors.primaryBlueColor
                                  : AppColors.mediumGrey,
                            ),
                            SizedBox(width: 8),
                            AppText(
                              text: 'Walk-in Customer',
                              style: appTextStyle(
                                13,
                                FontWeight.w600,
                                (bill.customerId == null)
                                    ? AppColors.primaryBlueColor
                                    : AppColors.primaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Search field
                    Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: TextField(
                        controller: searchController,
                        textCapitalization: TextCapitalization.characters,
                        onChanged: (_) => setDialogState(() {}),
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search Customer',
                          hintStyle: appTextStyle(
                            13,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            size: 20,
                            color: AppColors.mediumGrey,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: AppColors.primaryBlueColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 10),
                    // Customer list
                    Expanded(
                      child: customers.isEmpty
                          ? Center(
                              child: AppText(
                                text: 'No customers found',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.mediumGrey,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: customers.length,
                              separatorBuilder: (_, __) => Divider(
                                height: 1,
                                color: Colors.grey.shade200,
                              ),
                              itemBuilder: (context, index) {
                                final customer = customers[index];
                                final isSelected =
                                    bill.customerId == customer.id;
                                return InkWell(
                                  onTap: () {
                                    bill.customerId = customer.id;
                                    bill.customerName = customer.name;
                                    kotController.setSelectedCustomer(
                                      customer.id,
                                    );
                                    Navigator.pop(dialogContext);
                                    setState(() {});
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    color: isSelected
                                        ? AppColors.primaryBlueColor
                                            .withOpacity(0.05)
                                        : Colors.white,
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              AppText(
                                                text: customer.name ?? '',
                                                style: appTextStyle(
                                                  13,
                                                  FontWeight.w600,
                                                  AppColors.primaryTextColor,
                                                ),
                                              ),
                                              if (customer.mobileNumber !=
                                                      null &&
                                                  customer.mobileNumber!
                                                      .isNotEmpty)
                                                AppText(
                                                  text:
                                                      customer.mobileNumber!,
                                                  style: appTextStyle(
                                                    11,
                                                    FontWeight.w400,
                                                    AppColors.mediumGrey,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (isSelected)
                                          Icon(
                                            Icons.check_circle_rounded,
                                            size: 18,
                                            color:
                                                AppColors.primaryBlueColor,
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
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

  // ==================== REMOVED ITEMS SECTION ====================

  Widget _buildRemovedItemsSection(
    KotController controller,
    double width,
    double height,
  ) {
    final removedItems = controller.removedBillItems;
    final isTablet = width > 600;

    return Container(
      padding: EdgeInsets.all(isTablet ? 20 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isTablet ? 16 : 12),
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
          // Header
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(isTablet ? 10 : 8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.remove_shopping_cart_rounded,
                  size: isTablet ? 22 : 18,
                  color: Colors.orange.shade700,
                ),
              ),
              SizedBox(width: 10),
              AppText(
                text: 'Removed Items',
                style: appTextStyle(
                  isTablet ? 17 : 15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              Spacer(),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 14 : 10,
                  vertical: isTablet ? 6 : 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${removedItems.length} ${removedItems.length == 1 ? 'item' : 'items'}',
                  style: TextStyle(
                    fontSize: isTablet ? 14 : 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange.shade700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: isTablet ? 18 : 14),

          // Items list
          ListView.separated(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: removedItems.length,
            separatorBuilder: (context, index) => Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Divider(
                height: 1,
                thickness: 1,
                color: AppColors.mediumGrey.withAlpha(30),
              ),
            ),
            itemBuilder: (context, index) {
              final item = removedItems[index];
              final itemName = item['itemName'] ?? 'Item #${item['kotItemId']}';
              final qty = item['quantity'] is num
                  ? (item['quantity'] as num).toDouble()
                  : 0.0;
              final reason = item['reason'] ?? '';

              return Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Item number
                    AppText(
                      text: "${index + 1}.",
                      style: appTextStyle(
                        isTablet ? 15 : 13,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(width: 8),

                    // Item details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: itemName,
                            style: appTextStyle(
                              isTablet ? 14 : 12,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: isTablet ? 14 : 12,
                                color: AppColors.mediumGrey,
                              ),
                              SizedBox(width: 4),
                              Expanded(
                                child: AppText(
                                  text: reason,
                                  style: appTextStyle(
                                    isTablet ? 13 : 11,
                                    FontWeight.w400,
                                    AppColors.mediumGrey,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 10),

                    // Quantity
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? 14 : 10,
                        vertical: isTablet ? 7 : 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.hintTextColor.withOpacity(0.3),
                        ),
                      ),
                      child: AppText(
                        text: qty % 1 == 0
                            ? qty.toInt().toString()
                            : qty.toStringAsFixed(1),
                        style: appTextStyle(
                          isTablet ? 14 : 12,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ),
                    SizedBox(width: 8),

                    // Revert button
                    GestureDetector(
                      onTap: () {
                        final kotItemId = item['kotItemId'] as int;
                        controller.revertRemovedItem(kotItemId);
                      },
                      child: Container(
                        padding: EdgeInsets.all(isTablet ? 8 : 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          Icons.undo_rounded,
                          size: isTablet ? 20 : 16,
                          color: AppColors.primaryBlueColor,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ==================== TAX TYPE SECTION ====================

  Widget _buildTaxTypeSection(KotController controller) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 20 : 16,
        vertical: isTablet ? 16 : 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isTablet ? 16 : 12),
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
            size: isTablet ? 24 : 20,
            color: AppColors.primaryBlueColor,
          ),
          SizedBox(width: 10),
          Text(
            'Tax:',
            style: TextStyle(
              fontSize: isTablet ? 16 : 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryTextColor,
            ),
          ),
          SizedBox(width: 12),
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
                      horizontal: isTablet ? 28 : 20,
                      vertical: isTablet ? 10 : 8,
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
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      'GST',
                      style: TextStyle(
                        fontSize: isTablet ? 15 : 13,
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
                    duration: Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(
                      horizontal: isTablet ? 28 : 20,
                      vertical: isTablet ? 10 : 8,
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
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      'IGST',
                      style: TextStyle(
                        fontSize: isTablet ? 15 : 13,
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

  // ==================== INVOICE DISCOUNT SECTION ====================

  Widget _buildInvoiceDiscountSection(
    KotController controller,
    double originalTotal,
    bool isTablet,
    double width,
    double height,
  ) {
    final billDiscountAmount = (originalTotal * controller.invoiceDiscountPercent) / 100;
    return Container(
      padding: EdgeInsets.all(isTablet ? 20 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isTablet ? 16 : 12),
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
                padding: EdgeInsets.all(isTablet ? 10 : 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.discount_rounded,
                  size: isTablet ? 22 : 18,
                  color: AppColors.primaryBlueColor,
                ),
              ),
              SizedBox(width: 10),
              AppText(
                text: 'Invoice Discount',
                style: appTextStyle(
                  isTablet ? 17 : 15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              Spacer(),
              if (controller.invoiceDiscountPercent > 0) ...[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isTablet ? 14 : 10,
                    vertical: isTablet ? 6 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '- ₹${billDiscountAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: isTablet ? 15 : 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: isTablet ? 18 : 14),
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
                    controller: _invoiceDiscountController,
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
              _buildDiscountChip('5%', 5.0, controller),
              SizedBox(width: 6),
              _buildDiscountChip('10%', 10.0, controller),
              SizedBox(width: 6),
              _buildDiscountChip('15%', 15.0, controller),
            ],
          ),
          if (controller.invoiceDiscountPercent > 0) ...[
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 16 : 12,
                vertical: isTablet ? 12 : 10,
              ),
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
                        size: isTablet ? 19 : 16,
                        color: AppColors.primaryBlueColor,
                      ),
                      SizedBox(width: 8),
                      Text(
                        '${controller.invoiceDiscountPercent.toStringAsFixed(1)}% discount applied',
                        style: TextStyle(
                          fontSize: isTablet ? 15 : 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryBlueColor,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {
                      controller.clearInvoiceDiscount();
                      _invoiceDiscountController.clear();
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
                          fontSize: isTablet ? 14 : 12,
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
    KotController controller,
  ) {
    final isSelected = controller.invoiceDiscountPercent == value;
    return GestureDetector(
      onTap: () {
        if (isSelected) {
          controller.clearInvoiceDiscount();
          _invoiceDiscountController.clear();
        } else {
          controller.setInvoiceDiscountPercent(value);
          _invoiceDiscountController.text = value.toStringAsFixed(0);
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

  // ==================== PAYMENT METHODS SECTION ====================

  Widget _buildPaymentMethodsSection(
    KotController controller,
    GeneratedBill bill,
    double total,
    bool isTablet,
    double width,
    double height,
  ) {
    return Container(
      padding: EdgeInsets.all(isTablet ? 20 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isTablet ? 20 : 16),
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
                padding: EdgeInsets.all(isTablet ? 10 : 8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.payment_rounded,
                  size: isTablet ? 22 : 18,
                  color: Colors.green.shade600,
                ),
              ),
              SizedBox(width: 10),
              AppText(
                text: 'Payment Method',
                style: appTextStyle(
                  isTablet ? 17 : 15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: isTablet ? 18 : 14),
          Consumer<PaymentServicesController>(
            builder: (context, paymentController, child) {
              final paymentMethod = controller.selectedPaymentMethod;
              return Column(
                children: [
                  // Payment Method Grid
                  Wrap(
                    spacing: isTablet ? 12 : 10,
                    runSpacing: isTablet ? 12 : 10,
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
                          onTap: () {
                            final hasCustomer = (bill.customerId != null && bill.customerId != 0) ||
                                (controller.selectedCustomerId != null && controller.selectedCustomerId != 0);
                            if (!hasCustomer || controller.isWalkIn) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(
                                        Icons.error_outline,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Text(
                                          'Credit payment requires a customer. Please select a customer first.',
                                        ),
                                      ),
                                    ],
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
                            controller.setSelectedPaymentMethod("Credit");
                          },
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

                  // Cash received section
                  if (paymentMethod == "Cash") ...[
                    Consumer<GeneralSettingsController>(
                      builder: (context, generalSettingsController, child) {
                        final branchId = controller.selectedBranchId;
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
                              SizedBox(height: 16),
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
                        return SizedBox.shrink();
                      },
                    ),
                  ],

                  // Split payment details
                  if (paymentMethod == "Split Payment" &&
                      controller.splitPayments.isNotEmpty) ...[
                    SizedBox(height: 16),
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

  Widget _buildPaymentChip({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? 20 : 14,
          vertical: isTablet ? 13 : 10,
        ),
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
          borderRadius: BorderRadius.circular(isTablet ? 14 : 12),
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
              size: isTablet ? 22 : 18,
              color: isSelected ? Colors.white : Colors.grey.shade600,
            ),
            SizedBox(width: isTablet ? 8 : 6),
            Text(
              title,
              style: TextStyle(
                fontSize: isTablet ? 15 : 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== CASH RECEIVED SECTION ====================

  Widget _buildCashReceivedSection(
    double total,
    bool isTablet,
    double width,
    double height,
    KotController controller, {
    bool showCashReceived = true,
    bool showCashBalance = true,
  }) {
    final balance = controller.cashReceived - total;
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
                children: controller
                    .getQuickAmountSuggestions(overrideTotal: total)
                    .map((suggestion) {
                      return Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: _buildQuickAmountButton(
                          suggestion['amount'],
                          suggestion['label'],
                          controller,
                        ),
                      );
                    })
                    .toList(),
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
    KotController controller,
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

  // ==================== SPLIT PAYMENT SUMMARY ====================

  Widget _buildSplitPaymentSummary(
    double total,
    double height,
    KotController controller,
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
          }),
        ],
      ),
    );
  }

  // ==================== SPLIT PAYMENT DIALOG ====================

  void _showSplitPaymentDialog(
    double totalAmount,
    KotController kotController,
  ) {
    final TextEditingController amountController = TextEditingController();
    String selectedMethod = "Cash";
    List<Map<String, dynamic>> tempPayments = List.from(
      kotController.splitPayments,
    );

    final paymentController = Provider.of<PaymentServicesController>(
      context,
      listen: false,
    );

    final bill = kotController.selectedGeneratedBill;
    final hasCustomer = bill != null && bill.customerId != null && bill.customerId != 0;
    List<String> availableMethods = [];
    if (paymentController.cash) availableMethods.add("Cash");
    if (paymentController.card) availableMethods.add("Card");
    if (paymentController.upi) availableMethods.add("UPI");
    if (paymentController.credit && hasCustomer) availableMethods.add("Credit");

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
                tempPayments.fold(
                  0.0,
                  (sum, p) => sum + (p['amount'] as num).toDouble(),
                );
            final paidAmount = totalAmount - remainingAmount;
            final progress = totalAmount > 0
                ? (paidAmount / totalAmount).clamp(0.0, 1.0)
                : 0.0;

            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.call_split_rounded,
                            size: 20,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Split Payment",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryTextColor,
                                ),
                              ),
                              Text(
                                "Total: ₹${totalAmount.toStringAsFixed(2)}",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.mediumGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Icon(Icons.close, color: AppColors.mediumGrey),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),

                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          remainingAmount <= 0
                              ? Colors.green
                              : AppColors.primaryBlueColor,
                        ),
                        minHeight: 6,
                      ),
                    ),
                    SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Paid: ₹${paidAmount.toStringAsFixed(0)}",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade600,
                          ),
                        ),
                        Text(
                          "Remaining: ₹${remainingAmount.toStringAsFixed(0)}",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: remainingAmount > 0
                                ? Colors.orange.shade600
                                : Colors.green.shade600,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),

                    // Payment method selection
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableMethods.map((method) {
                        final isMethodSelected = selectedMethod == method;
                        return GestureDetector(
                          onTap: () {
                            setDialogState(() {
                              selectedMethod = method;
                            });
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isMethodSelected
                                  ? AppColors.primaryBlueColor
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _getPaymentIcon(method),
                                  size: 16,
                                  color: isMethodSelected
                                      ? Colors.white
                                      : Colors.grey.shade600,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  method,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isMethodSelected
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
                    SizedBox(height: 14),

                    // Amount input
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        prefixText: '₹ ',
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: AppColors.primaryBlueColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 10),

                    // Quick amount buttons
                    if (remainingAmount > 0)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildSplitQuickButton(
                            "Full",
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
                        ],
                      ),
                    SizedBox(height: 14),

                    // Add button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final amount =
                              double.tryParse(amountController.text) ?? 0.0;
                          if (amount > 0) {
                            setDialogState(() {
                              tempPayments.add({
                                'paymentMethod': selectedMethod,
                                'amount': amount,
                              });
                              amountController.clear();
                            });
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          "Add Payment",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 12),

                    // Added payments list
                    if (tempPayments.isNotEmpty) ...[
                      Container(
                        constraints: BoxConstraints(maxHeight: 150),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: tempPayments.length,
                          itemBuilder: (context, index) {
                            final payment = tempPayments[index];
                            return Container(
                              margin: EdgeInsets.only(bottom: 6),
                              padding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _getPaymentIcon(payment['paymentMethod']),
                                    size: 16,
                                    color: AppColors.primaryBlueColor,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      payment['paymentMethod'],
                                      style: TextStyle(fontSize: 13),
                                    ),
                                  ),
                                  Text(
                                    "₹${(payment['amount'] as num).toStringAsFixed(0)}",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryBlueColor,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () {
                                      setDialogState(() {
                                        tempPayments.removeAt(index);
                                      });
                                    },
                                    child: Icon(
                                      Icons.close,
                                      size: 18,
                                      color: Colors.red.shade400,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      SizedBox(height: 10),
                    ],

                    // Done button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          kotController.setSplitPayments(tempPayments);
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: AppColors.primaryBlueColor,
                            width: 1.5,
                          ),
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          "Done",
                          style: TextStyle(
                            color: AppColors.primaryBlueColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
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

  // ==================== BOTTOM BAR ====================

  Widget _buildBottomBar(
    KotController controller,
    double subtotal,
    double taxAmount,
    double total,
    bool isTablet,
    double width,
    double height, {
    bool inlineMode = false,
  }) {
    // In inline mode (tablet landscape right panel), use border instead of shadow on top
    final decoration = inlineMode
        ? BoxDecoration(
            color: AppColors.whiteColor,
            border: Border(
              top: BorderSide(
                color: AppColors.mediumGrey.withOpacity(0.2),
                width: 1,
              ),
            ),
          )
        : const BoxDecoration(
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
          );

    return Container(
      width: double.infinity,
      decoration: decoration,
      padding: EdgeInsets.symmetric(
        vertical: isTablet ? 20 : height * 0.025,
        horizontal: isTablet ? 24 : width * 0.05,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sub Total, Tax & Total Row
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
                          isTablet ? 14 : 11,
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
                          isTablet ? 14 : 11,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      SizedBox(width: 3),
                      AppText(
                        text: "₹${taxAmount.toStringAsFixed(2)}",
                        style: appTextStyle(
                          isTablet ? 14 : 11,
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
                  isTablet ? 20 : 16,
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

          // Close & Finish Buttons
          Row(
            children: [
              // Close Button
              Expanded(
                flex: 1,
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      vertical: isTablet ? 16 : height * 0.015,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: AppText(
                        text: "Close",
                        style: appTextStyle(
                          isTablet ? 15 : 12,
                          FontWeight.w700,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(width: 8),

              // Finish Button
              Expanded(
                flex: 1,
                child: GestureDetector(
                  onTap: () async {
                    final bill = controller.selectedGeneratedBill;
                    if (bill == null) return;

                    // Validate items exist
                    if (bill.items == null || bill.items!.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 10),
                              const Text('No items in the bill'),
                            ],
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

                    // Validate payment method
                    if (controller.selectedPaymentMethod.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 10),
                              const Text('Please select a payment method'),
                            ],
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

                    // Validate credit payment requires a customer
                    final hasCustomerForBill = (bill.customerId != null && bill.customerId != 0) ||
                        (controller.selectedCustomerId != null && controller.selectedCustomerId != 0);
                    if ((controller.selectedPaymentMethod == 'Credit' && (!hasCustomerForBill || controller.isWalkIn)) ||
                        (controller.selectedPaymentMethod == 'Split Payment' &&
                            controller.splitPayments.any((p) => p['paymentMethod'] == 'Credit') &&
                            (!hasCustomerForBill || controller.isWalkIn))) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Credit payment requires a customer. Please select a customer first.',
                                ),
                              ),
                            ],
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

                    // Validate split payment
                    if (controller.selectedPaymentMethod == 'Split Payment' &&
                        controller.splitPayments.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 10),
                              const Text('Please add split payment details'),
                            ],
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

                    // Check general settings for cash validation
                    final generalSettingsController =
                        Provider.of<GeneralSettingsController>(
                          context,
                          listen: false,
                        );
                    final branchId = controller.selectedBranchId;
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

                    // Validate cash received amount for cash payment
                    if (controller.selectedPaymentMethod == "Cash" &&
                        showCashReceived &&
                        controller.cashReceived <= 0) {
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

                    // Validate cash received is sufficient
                    if (controller.selectedPaymentMethod == "Cash" &&
                        showCashReceived &&
                        controller.cashReceived < total) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Cash received (₹${controller.cashReceived.toStringAsFixed(2)}) is less than total amount (₹${total.toStringAsFixed(2)})',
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

                    // Use generateBillFromKot for quick bills (delivery/takeaway),
                    // settleBill for regular table KOT bills
                    final Map<String, dynamic>? response;
                    if (bill.isDelivery) {
                      response = await controller.settleDeliveryOrder(
                        context: context,
                        bill: bill,
                        taxType: controller.taxType,
                        paymentMethod: controller.selectedPaymentMethod,
                        splitPayments: controller.splitPayments,
                        invoiceDiscountPercent: controller.invoiceDiscountPercent,
                        cashGiven:
                            controller.selectedPaymentMethod == "Cash" &&
                                controller.cashReceived > 0
                            ? controller.cashReceived
                            : null,
                      );
                    } else if (bill.isQuickBill) {
                      response = await controller.generateBillFromKot(
                        context: context,
                        bill: bill,
                        taxType: controller.taxType,
                        paymentMethod: controller.selectedPaymentMethod == "Cash on Delivery"
                            ? null
                            : controller.selectedPaymentMethod,
                        splitPayments: controller.splitPayments,
                        invoiceDiscountPercent: controller.invoiceDiscountPercent,
                        cashGiven:
                            controller.selectedPaymentMethod == "Cash" &&
                                controller.cashReceived > 0
                            ? controller.cashReceived
                            : null,
                      );
                    } else {
                      response = await controller.settleBill(
                        context: context,
                        bill: bill,
                        taxType: controller.taxType,
                        paymentMethod: controller.selectedPaymentMethod == "Cash on Delivery"
                            ? null
                            : controller.selectedPaymentMethod,
                        splitPayments: controller.splitPayments,
                        invoiceDiscountPercent: controller.invoiceDiscountPercent,
                        cashGiven:
                            controller.selectedPaymentMethod == "Cash" &&
                                controller.cashReceived > 0
                            ? controller.cashReceived
                            : null,
                        removeItems: controller.removedBillItems,
                      );
                    }

                    if (response != null && mounted) {
                      log('Generate Bill Response: $response');
                      final billNo = response['billNo']?.toString();
                      log('Bill No: $billNo');

                      // Clear selected bill and refresh generated bills list
                      controller.clearSelectedGeneratedBill();
                      controller.fetchGeneratedBills(
                        branchId: controller.selectedBranchId ?? 0,
                      );

                      // Print receipt if billNo is available
                      if (billNo != null && billNo.isNotEmpty) {
                        await _fetchAndPrintReceipt(billNo);
                      } else {
                        if (mounted) {
                          Navigator.pop(context, true);
                        }
                      }
                    }
                  },

                  child: Container(
                    padding: EdgeInsets.symmetric(
                      vertical: isTablet ? 16 : height * 0.015,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade600, Colors.green.shade500],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.3),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: AppText(
                        text: "Settle Bill",
                        style: appTextStyle(
                          isTablet ? 15 : 12,
                          FontWeight.w600,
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

  /// Fetch invoice and print thermal receipt after settle bill
  Future<void> _fetchAndPrintReceipt(String billNo) async {
    _showPrintingDialog();

    try {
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

      // Fetch invoice and template settings in parallel
      final invoiceFuture = invoiceController.getInvoiceDetails(
        context: context,
        invoiceId: billNo,
        showLoader: false,
      );
      final templateFuture = templateController.fetchSelectedTemplateSettings(
        context: context,
        showLoader: false,
      );

      final invoice = await invoiceFuture;
      await templateFuture;

      // Close printing dialog
      if (mounted) Navigator.of(context).pop();

      if (invoice == null) {
        _showResultSnackBar(
          message: 'Bill #$billNo settled! Could not fetch for printing.',
          isSuccess: true,
        );
        if (mounted) Navigator.pop(context, true);
        return;
      }

      // Check if thermal printer is available
      if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
        _showResultSnackBar(
          message: 'Bill #$billNo settled! No printer connected.',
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

      // Get store details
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

      // Convert invoice to receipt data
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
              'Bill settled! Print failed: ${printResult.message ?? "Unknown error"}',
          isSuccess: false,
        );
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      log('Error in direct print: $e');
      if (mounted) Navigator.of(context).pop();

      _showResultSnackBar(
        message: 'Bill settled! Print error occurred.',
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
}
