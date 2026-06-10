import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/model/receipt_template/printer_config_model.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_customers_request_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/kot_screens/kot_screen.dart';
import 'package:accounting_flutter/views/kot_screens/model/kot_printer_list_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/table_status_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/widgets/cart_items_widget.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetBranchDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/custom_app_bar.dart';

class GenerateKotScreen extends StatefulWidget {
  const GenerateKotScreen({super.key});

  @override
  State<GenerateKotScreen> createState() => _GenerateKotScreenState();
}

class _GenerateKotScreenState extends State<GenerateKotScreen> {
  final TextEditingController _invoiceDiscountController =
      TextEditingController();
  final TextEditingController _kotNoteController = TextEditingController();
  final TextEditingController _cashReceivedController = TextEditingController();

  // Customer state
  int? _selectedCustomerId;
  bool _isWalkIn = true;
  final TextEditingController _walkInNameController = TextEditingController();
  late ThermalPrintService _thermalPrintService; 

  // KOT Printers support
  List<KotPrinterListResponseModel> _apiPrinters = [];
  bool _isLoadingPrinters = true;
  bool _kotBluetoothEnabled = false;
  bool _kotIs80mm = true;
  List<String> _printerErrors = [];
  List<String> _printerSuccesses = [];
  final List<KotPrinterListResponseModel> _failedApiPrinters = [];

  // Quick Bill: whether to also print KOT to kitchen printers
  // Now driven by GeneralSettings API (sendKotToKitchen)
 
  @override
  void initState() {
    super.initState();
    _thermalPrintService = ThermalPrintService();
    _loadKotPrinters();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final customerController = Provider.of<CustomerController>(
        context,
        listen: false,
      );
      if (customerController.allCustomers.isEmpty) {
        customerController.getCustomers(context: context);
      }

      // Fetch payment services for Quick Bill flow
      final kotController = Provider.of<KotController>(context, listen: false);
      kotController.fetchPermissions(context: context);
      // Fetch general settings for print preferences (Quick Bill & Dine In)
      Provider.of<GeneralSettingsController>(context, listen: false)
          .fetchGeneralSettings(context: context);
      if (!kotController.isTableRequired) {

        final paymentController = Provider.of<PaymentServicesController>(
          context,
          listen: false,
        );
        paymentController
            .fetchPaymentServices(
              context: context,
              branchId: kotController.selectedBranchId,
            )
            .then((_) {
              final isDelivery = (kotController.selectedOrderType?.name?.toLowerCase().contains('delivery') ?? false);
              if (isDelivery) {
                kotController.setSelectedPaymentMethod("Cash on Delivery");
              } else if (paymentController.cash) {
                kotController.setSelectedPaymentMethod("Cash");
              } else if (paymentController.card) {
                kotController.setSelectedPaymentMethod("Card");
              } else if (paymentController.upi) {
                kotController.setSelectedPaymentMethod("UPI");
              } else if (paymentController.credit && _selectedCustomerId != null) {
                kotController.setSelectedPaymentMethod("Credit");
              } else if (paymentController.split) {
                kotController.setSelectedPaymentMethod("Split Payment");
              }
            });
      }
    });
  }

  Future<void> _loadKotPrinters() async {
    try {
      final btEnabled = await SecureStorage.getKotBluetoothEnabled();
      final paperSize = await SecureStorage.getKotPaperSize();

      if (!mounted) return;
      final kotController = context.read<KotController>();
      final branchId = kotController.selectedBranchId;

      if (branchId != null) {
        await kotController.fetchKotPrinters(
          context: context,
          branchId: branchId,
        );
      }

      if (mounted) {
        setState(() {
          _apiPrinters = kotController.kotPrinterList;
          _kotBluetoothEnabled = btEnabled;
          _kotIs80mm = paperSize == '80';
          _isLoadingPrinters = false;
        });
        log('KOT printers loaded: ${_apiPrinters.length}, BT: $btEnabled, paper: ${paperSize}mm');
      }
    } catch (e) {
      log('Error loading KOT printers: $e');
      if (mounted) {
        setState(() => _isLoadingPrinters = false);
      }
    }
  }

  @override
  void dispose() {
    _invoiceDiscountController.dispose();
    _kotNoteController.dispose();
    _cashReceivedController.dispose();
    _walkInNameController.dispose();
    super.dispose();
  }

  Future<void> _onRefreshCustomers() async {
    final customerController = Provider.of<CustomerController>(
      context,
      listen: false,
    );
    await customerController.getCustomers(context: context);
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    return Consumer<KotController>(
      builder: (context, controller, child) {
        final subtotal = controller.subtotalAmount;
        final taxAmount = controller.totalTax;
        final total = controller.totalAmount;
        final discount = controller.totalDiscount;

        final isQuickBill = !controller.isTableRequired;

        return Scaffold(
          appBar: CustomAppBar(
            title: isQuickBill
                ? "Quick Bill"
                : "Generate Kitchen Order Ticket",
            centerTitle: true,
          ),
          bottomNavigationBar:
              itemTotalButton(subtotal, taxAmount, total, discount),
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
                      SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon:
                            Icon(Icons.add, color: AppColors.primaryBlueColor),
                        label: Text(
                          "Add Items",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: AppColors.primaryBlueColor, width: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _onRefreshCustomers,
                  child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: height * 0.02,
                      horizontal: width * 0.03,
                    ),
                    child: Column(
                      children: [
                        orderAndTableWidget(),
                        SizedBox(height: height * 0.02),

                        // Customer Section
                        _buildCustomerSection(width),
                        SizedBox(height: height * 0.02),

                        CartItemsWidget(
                          onAddMoreItems: () {
                            Navigator.pop(context);
                          },
                          canManageDiscount: false,
                        ),

                        SizedBox(height: isTablet ? 20 : height * 0.02),

                        // Tax Type Section (Quick Bill only)
                        if (isQuickBill) ...[
                          _buildTaxTypeSection(controller),
                          SizedBox(height: isTablet ? 20 : height * 0.02),
                        ],

                        // Payment Method Section (Quick Bill only)
                        if (isQuickBill) ...[
                          _buildPaymentMethodsSection(
                              controller, total, isTablet, width, height),
                          SizedBox(height: isTablet ? 20 : height * 0.02),
                        ],

                        // KOT Note Section (hidden)
                        // _buildKotNoteSection(controller),

                        SizedBox(height: height * 0.02),
                      ],
                    ),
                  ),
                ),
                ),
        );
      },
    );
  }

  // ==================== ORDER & TABLE WIDGET ====================

  Widget orderAndTableWidget() {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;

    return Consumer<KotController>(
      builder: (context, controller, child) {
        return Column(
          children: [
            Container(
              width: width,
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.circular(12),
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
                horizontal: width * 0.04,
                vertical: height * 0.012,
              ),
              child: Column(
                children: [
                  // Order Type Row
                  Row(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 18,
                        color: AppColors.primaryBlueColor,
                      ),
                      SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: "Order Type",
                            style: appTextStyle(
                                10, FontWeight.w500, AppColors.mediumGrey),
                          ),
                          SizedBox(height: 2),
                          AppText(
                            text:
                                controller.selectedOrderType?.name ?? '-',
                            style: appTextStyle(12, FontWeight.w700,
                                AppColors.primaryTextColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      Spacer(),
                      GestureDetector(
                        onTap: () {
                          controller.toggleOrderTypeDropdown();
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: controller.isOrderTypeDropdownOpen
                                ? AppColors.primaryBlueColor
                                : AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.primaryBlueColor,
                              width: 1.5,
                            ),
                          ),
                          child: AppText(
                            text: "Change",
                            style: appTextStyle(
                              10,
                              FontWeight.w600,
                              controller.isOrderTypeDropdownOpen
                                  ? AppColors.whiteColor
                                  : AppColors.primaryBlueColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Divider (only if table is needed)
                  if (controller.isTableRequired)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.mediumGrey.withAlpha(30),
                    ),
                  ),

                  // Table Row (only if table is needed)
                  if (controller.isTableRequired)
                  Row(
                    children: [
                      Icon(
                        controller.isMergedOrder
                            ? Icons.merge_type_rounded
                            : Icons.grid_view_rounded,
                        size: 18,
                        color: AppColors.primaryBlueColor,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: controller.isMergedOrder
                                  ? "Merged Tables"
                                  : "Table",
                              style: appTextStyle(
                                  10, FontWeight.w500, AppColors.mediumGrey),
                            ),
                            SizedBox(height: 2),
                            if (controller.isMergedOrder)
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: controller.mergedTables.map((table) {
                                  final isPrimary =
                                      table == controller.selectedTable;
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isPrimary
                                          ? AppColors.primaryBlueColor
                                          : AppColors.lightPurple
                                              .withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(6),
                                      border: isPrimary
                                          ? null
                                          : Border.all(
                                              color: AppColors.lightPurple
                                                  .withOpacity(0.4),
                                              width: 1,
                                            ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (isPrimary) ...[
                                          Icon(
                                            Icons.star_rounded,
                                            size: 10,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 3),
                                        ],
                                        Text(
                                          table,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: isPrimary
                                                ? Colors.white
                                                : AppColors.lightPurple,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              )
                            else
                              AppText(
                                text: controller.selectedTableName ?? controller.selectedTable ?? '-',
                                style: appTextStyle(12, FontWeight.w700,
                                    AppColors.primaryTextColor),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      if (!controller.isMergedOrder)
                        GestureDetector(
                          onTap: () {
                            controller.toggleTableDropdown();
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: controller.isTableDropdownOpen
                                  ? AppColors.primaryBlueColor
                                  : AppColors.whiteColor,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.primaryBlueColor,
                                width: 1.5,
                              ),
                            ),
                            child: AppText(
                              text: "Change",
                              style: appTextStyle(
                                10,
                                FontWeight.w600,
                                controller.isTableDropdownOpen
                                    ? AppColors.whiteColor
                                    : AppColors.primaryBlueColor,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (controller.isOrderTypeDropdownOpen) orderTypeDropdown(),
            if (controller.isTableRequired && controller.isTableDropdownOpen) tableDropdown(),
          ],
        );
      },
    );
  }

  Widget orderTypeDropdown() {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;

    return Consumer<KotController>(
      builder: (context, controller, child) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          height: controller.orderTypes.length > 5
              ? height * 0.3
              : null,
          width: width,
          margin: EdgeInsets.only(top: height * 0.01),
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppColors.mediumGrey.withAlpha(50),
                spreadRadius: 2,
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ListView.builder(
              shrinkWrap: controller.orderTypes.length <= 5,
              padding: EdgeInsets.symmetric(
                vertical: height * 0.01,
                horizontal: width * 0.02,
              ),
              itemCount: controller.orderTypes.length,
              itemBuilder: (context, index) {
                final orderType = controller.orderTypes[index];
                final isSelected =
                    orderType.id == controller.selectedOrderType?.id;

                return GestureDetector(
                  onTap: () {
                    controller.setSelectedOrderType(orderType);
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: height * 0.015),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryBlueColor.withOpacity(0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: width * 0.04,
                      ),
                      child: Row(
                        children: [
                          AppText(
                            text: orderType.name ?? '',
                            style: appTextStyle(
                              14,
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                              isSelected
                                  ? AppColors.primaryBlueColor
                                  : AppColors.primaryTextColor,
                            ),
                          ),
                          Spacer(),
                          if (isSelected)
                            Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: AppColors.primaryBlueColor,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget tableDropdown() {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;

    return Consumer<KotController>(
      builder: (context, controller, child) {
        // Filter tables by tableType when a Dine order type is selected
        final selectedOrderTypeName = controller.selectedOrderType?.name ?? '';
        final lowerOrderType = selectedOrderTypeName.toLowerCase();
        final bool isDineType = lowerOrderType.contains('dine');

        final filteredTables = isDineType
            ? controller.tableList.where((t) {
                final tableStatus = controller.tableStatuses.firstWhere(
                  (ts) => ts.tableNo == t,
                  orElse: () => TableStatusResponseModel(tableNo: t),
                );
                final tableType = (tableStatus.tableType ?? '').toLowerCase();
                return tableType == lowerOrderType;
              }).toList()
            : controller.tableList;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          height: height * 0.3,
          width: width,
          margin: EdgeInsets.only(top: height * 0.01),
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppColors.mediumGrey.withAlpha(50),
                spreadRadius: 2,
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: filteredTables.isEmpty
                ? Center(
                    child: AppText(
                      text: 'No tables available for $selectedOrderTypeName',
                      style: appTextStyle(
                        14,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                  )
                : ListView.builder(
              padding: EdgeInsets.symmetric(
                vertical: height * 0.01,
                horizontal: width * 0.02,
              ),
              itemCount: filteredTables.length,
              itemBuilder: (context, index) {
                final table = filteredTables[index];
                final isSelected = table == controller.selectedTable;
                final tableStatus = controller.tableStatuses.firstWhere(
                  (t) => t.tableNo == table,
                  orElse: () => TableStatusResponseModel(tableNo: table),
                );
                final displayName = tableStatus.tableName ?? table;

                return GestureDetector(
                  onTap: () {
                    controller.setSelectedTable(table, tableName: tableStatus.tableName);
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: height * 0.015),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryBlueColor.withOpacity(0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: width * 0.04,
                      ),
                      child: Row(
                        children: [
                          AppText(
                            text: displayName,
                            style: appTextStyle(
                              14,
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                              isSelected
                                  ? AppColors.primaryBlueColor
                                  : AppColors.primaryTextColor,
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
        );
      },
    );
  }

  // ==================== CUSTOMER SECTION ====================

  Widget _buildCustomerSection(double width) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.mediumGrey.withAlpha(30),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: AppColors.primaryBlueColor,
              ),
              SizedBox(width: 8),
              AppText(
                text: 'Customer',
                style: appTextStyle(
                  13,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildCustomerDropdown(width)),
              SizedBox(width: width * 0.02),
              _buildQuickAddButton(),
              SizedBox(width: width * 0.02),
              _buildWalkInWidget(),
            ],
          ),
          if (_isWalkIn) ...[
            SizedBox(height: 10),
            _buildWalkInNameField(),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomerDropdown(double width) {
    return Consumer<CustomerController>(
      builder: (context, controller, child) {
        final customers = controller.allCustomers;

        return Autocomplete<Object>(
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (textEditingValue.text.isEmpty) {
              return customers;
            }
            return customers.where((customer) {
              return ((customer as dynamic).name ?? '').toLowerCase().contains(
                textEditingValue.text.toLowerCase(),
              );
            });
          },
          displayStringForOption: (customer) =>
              (customer as dynamic).name ?? '',
          onSelected: (customer) {
            setState(() {
              _selectedCustomerId = (customer as dynamic).id;
              _isWalkIn = false;
              _walkInNameController.clear();
              _updateControllerCustomer();
            });
          },
          fieldViewBuilder:
              (context, textEditingController, focusNode, onFieldSubmitted) {
            if (_isWalkIn && textEditingController.text.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                textEditingController.clear();
              });
            }

            if (_selectedCustomerId != null &&
                textEditingController.text.isEmpty &&
                !_isWalkIn) {
              final selectedCustomer =
                  customers.any(
                    (c) => (c as dynamic).id == _selectedCustomerId,
                  )
                  ? customers.firstWhere(
                      (c) => (c as dynamic).id == _selectedCustomerId,
                    )
                  : null;
              if (selectedCustomer != null) {
                textEditingController.text =
                    (selectedCustomer as dynamic).name ?? '';
              }
            }
            return Container(
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: textEditingController,
                focusNode: focusNode,
                onChanged: (value) {
                  if (value.isNotEmpty && _isWalkIn) {
                    setState(() {
                      _isWalkIn = false;
                    });
                  }
                },
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    final upper = newValue.text.toUpperCase();
                    if (upper == newValue.text) return newValue;
                    return TextEditingValue(
                      text: upper,
                      selection: newValue.selection,
                      composing: TextRange.empty,
                    );
                  }),
                ],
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
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  constraints: BoxConstraints(maxHeight: 200),
                  width: MediaQuery.of(context).size.width * 0.85,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: index < options.length - 1
                                ? Border(
                                    bottom: BorderSide(
                                      color: Colors.grey.shade200,
                                      width: 0.5,
                                    ),
                                  )
                                : null,
                          ),
                          child: AppText(
                            text: (option as dynamic).name ?? '',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQuickAddButton() {
    return GestureDetector(
      onTap: () => _showQuickAddCustomerDialog(),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.primaryBlueColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primaryBlueColor, width: 1),
        ),
        child: Icon(
          Icons.person_add_rounded,
          color: AppColors.primaryBlueColor,
          size: 22,
        ),
      ),
    );
  }

  Widget _buildWalkInNameField() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextField(
        controller: _walkInNameController,
        textCapitalization: TextCapitalization.words,
        style: appTextStyle(
          13,
          FontWeight.w500,
          AppColors.primaryTextColor,
        ),
        decoration: InputDecoration(
          hintText: 'Enter customer name (optional)',
          hintStyle: appTextStyle(
            13,
            FontWeight.w500,
            AppColors.mediumGrey,
          ),
          prefixIcon: Icon(
            Icons.person_outline,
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
    );
  }

  Widget _buildWalkInWidget() {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        setState(() {
          _isWalkIn = true;
          _selectedCustomerId = null;
          _updateControllerCustomer();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _isWalkIn ? AppColors.primaryBlueColor : AppColors.lightGrey,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primaryBlueColor, width: 1),
        ),
        child: AppText(
          text: "Walk In",
          style: appTextStyle(
            13,
            FontWeight.w500,
            _isWalkIn ? AppColors.whiteColor : AppColors.primaryBlueColor,
          ),
        ),
      ),
    );
  }

  void _updateControllerCustomer() {
    final kotController = Provider.of<KotController>(
      context,
      listen: false,
    );
    if (_isWalkIn) {
      kotController.setWalkIn();
    } else {
      kotController.setSelectedCustomer(_selectedCustomerId);
    }
  }

  void _showQuickAddCustomerDialog() {
    final nameController = TextEditingController();
    final mobileController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.person_add_rounded,
                  color: AppColors.primaryBlueColor,
                  size: 24,
                ),
              ),
              SizedBox(width: 12),
              AppText(
                text: "Quick Add Customer",
                style: appTextStyle(
                  18,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Name Field
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: "Customer Name *",
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                    ),
                    SizedBox(height: 6),
                    TextFormField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter customer name',
                        hintStyle: appTextStyle(
                          14,
                          FontWeight.w400,
                          AppColors.hintTextColor,
                        ),
                        prefixIcon: Icon(
                          Icons.person_outline,
                          size: 20,
                          color: AppColors.mediumGrey,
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
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.red.shade300),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: Colors.red.shade400,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter customer name';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
                SizedBox(height: 16),
                // Mobile Number Field
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: "Mobile Number *",
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                    ),
                    SizedBox(height: 6),
                    TextFormField(
                      controller: mobileController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        hintText: 'Enter 10-digit mobile number',
                        hintStyle: appTextStyle(
                          14,
                          FontWeight.w400,
                          AppColors.hintTextColor,
                        ),
                        prefixIcon: Icon(
                          Icons.phone_outlined,
                          size: 20,
                          color: AppColors.mediumGrey,
                        ),
                        counterText: '',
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
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.red.shade300),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: Colors.red.shade400,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter mobile number';
                        }
                        if (value.length != 10) {
                          return 'Mobile number must be 10 digits';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppText(
                text: "Cancel",
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext);
                  await _addQuickCustomer(
                    name: nameController.text.trim(),
                    mobileNumber: mobileController.text.trim(),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: AppText(
                text: "Add Customer",
                style: appTextStyle(14, FontWeight.w700, AppColors.whiteColor),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _addQuickCustomer({
    required String name,
    required String mobileNumber,
  }) async {
    final customerController = Provider.of<CustomerController>(
      context,
      listen: false,
    );
    final kotController = Provider.of<KotController>(
      context,
      listen: false,
    );

    final customerData = AddCustomersRequestModel(
      name: name,
      mobileNumber: mobileNumber,
      email: '',
      location: '',
      creditLimit: 0,
      openingBalance: 0,
      gstin: '',
      branchId: kotController.selectedBranchId ?? 0,
    );

    await customerController.addCustomer(
      context: context,
      customerData: customerData,
    );

    if (mounted) {
      final customers = customerController.allCustomers;
      final newCustomer = customers.where((c) {
        final customer = c as dynamic;
        return customer.mobileNumber == mobileNumber && customer.name == name;
      }).firstOrNull;

      if (newCustomer != null) {
        setState(() {
          _selectedCustomerId = (newCustomer as dynamic).id;
          _isWalkIn = false;
          _updateControllerCustomer();
        });
      }
    }
  }

  // ==================== TAX TYPE SECTION ====================

  Widget _buildTaxTypeSection(KotController controller) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: controller.taxType == 'GST'
                          ? AppColors.primaryBlueColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: controller.taxType == 'GST'
                          ? [
                              BoxShadow(
                                color: AppColors.primaryBlueColor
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
                  onTap: () => controller.setTaxType('IGST'),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: controller.taxType == 'IGST'
                          ? AppColors.primaryBlueColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: controller.taxType == 'IGST'
                          ? [
                              BoxShadow(
                                color: AppColors.primaryBlueColor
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
    );
  }

  // ==================== INVOICE DISCOUNT SECTION ====================

  Widget _buildInvoiceDiscountSection(
    KotController controller,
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
                    keyboardType:
                        TextInputType.numberWithOptions(decimal: true),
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
                      padding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
    KotController controller,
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
          color:
              isSelected ? AppColors.primaryBlueColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border:
              isSelected ? null : Border.all(color: Colors.grey.shade300),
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

  // ==================== KOT NOTE SECTION ====================

  Widget _buildKotNoteSection(KotController controller) {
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
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.note_alt_outlined,
                  size: 18,
                  color: Colors.orange.shade700,
                ),
              ),
              SizedBox(width: 10),
              AppText(
                text: 'KOT Note',
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              if (controller.kotNote.isNotEmpty) ...[
                Spacer(),
                GestureDetector(
                  onTap: () {
                    controller.setKotNote('');
                    _kotNoteController.clear();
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
            ],
          ),
          SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: TextField(
              controller: _kotNoteController,
              maxLines: 3,
              minLines: 2,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.primaryTextColor,
              ),
              decoration: InputDecoration(
                hintText: 'Add a note for this order...',
                hintStyle: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 14,
                  fontWeight: FontWeight.normal,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: InputBorder.none,
              ),
              onChanged: (value) {
                controller.setKotNote(value);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==================== PAYMENT METHOD SECTION ====================

  Widget _buildPaymentMethodsSection(
    KotController controller,
    double total,
    bool isTablet,
    double width,
    double height,
  ) {
    return Container(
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
                    15, FontWeight.w600, AppColors.primaryTextColor),
              ),
            ],
          ),
          SizedBox(height: 14),
          Consumer<PaymentServicesController>(
            builder: (context, paymentController, child) {
              final paymentMethod = controller.selectedPaymentMethod;
              return Column(
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      if (controller.selectedOrderType?.name?.toLowerCase().contains('delivery') ?? false)
                        _buildPaymentChip(
                          title: "Cash on Delivery",
                          icon: Icons.delivery_dining_rounded,
                          isSelected: paymentMethod == "Cash on Delivery",
                          onTap: () =>
                              controller.setSelectedPaymentMethod("Cash on Delivery"),
                        ),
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
                            if (_isWalkIn || _selectedCustomerId == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(Icons.error_outline, color: Colors.white),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Text('Credit payment requires a customer. Please select a customer first.'),
                                      ),
                                    ],
                                  ),
                                  backgroundColor: Colors.red,
                                  behavior: SnackBarBehavior.floating,
                                  margin: EdgeInsets.all(16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
                            controller
                                .setSelectedPaymentMethod("Split Payment");
                            _showSplitPaymentDialog(total, controller);
                          },
                        ),
                    ],
                  ),

                  // Cash received section
                  if (paymentMethod == "Cash") ...[
                    Consumer<GeneralSettingsController>(
                      builder:
                          (context, generalSettingsController, child) {
                        final branchId = controller.selectedBranchId;
                        final settings = generalSettingsController
                                .getGeneralSettings
                                .isNotEmpty
                            ? generalSettingsController.getGeneralSettings
                                .firstWhere(
                                (s) => s.branchId == branchId,
                                orElse: () => generalSettingsController
                                    .getGeneralSettings.first,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: "Cash Payment",
                style: appTextStyle(
                    14, FontWeight.w600, AppColors.primaryTextColor),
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
                      12, FontWeight.w600, AppColors.primaryBlueColor),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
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
                            12, FontWeight.w500, AppColors.hintTextColor),
                      ),
                      SizedBox(height: 6),
                      TextField(
                        controller: _cashReceivedController,
                        keyboardType: TextInputType.numberWithOptions(
                            decimal: true),
                        style: appTextStyle(
                            15, FontWeight.w600, AppColors.primaryTextColor),
                        decoration: InputDecoration(
                          prefixText: '₹ ',
                          prefixStyle: appTextStyle(15, FontWeight.w600,
                              AppColors.primaryTextColor),
                          hintText: '0.00',
                          hintStyle: appTextStyle(
                              15, FontWeight.w400, AppColors.hintTextColor),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 12, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                BorderSide(color: Colors.grey.shade300),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                BorderSide(color: Colors.grey.shade300),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                                color: AppColors.primaryBlueColor,
                                width: 1.5),
                          ),
                        ),
                        onChanged: (value) {
                          controller.setCashReceived(
                              double.tryParse(value) ?? 0.0);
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
                            12, FontWeight.w500, AppColors.hintTextColor),
                      ),
                      SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                            horizontal: 12, vertical: 14),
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
          color:
              isSelected ? AppColors.primaryBlueColor : AppColors.whiteColor,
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

  // ==================== SPLIT PAYMENT ====================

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

  void _showSplitPaymentDialog(
    double totalAmount,
    KotController kotController,
  ) {
    final TextEditingController amountController = TextEditingController();
    String selectedMethod = "Cash";
    List<Map<String, dynamic>> tempPayments =
        List.from(kotController.splitPayments);

    final paymentController =
        Provider.of<PaymentServicesController>(context, listen: false);

    final hasCustomer = !_isWalkIn && _selectedCustomerId != null;
    List<String> availableMethods = [];
    if (paymentController.cash) availableMethods.add("Cash");
    if (paymentController.card) availableMethods.add("Card");
    if (paymentController.upi) availableMethods.add("UPI");
    if (paymentController.credit && hasCustomer) availableMethods.add("Credit");

    if (availableMethods.isNotEmpty) selectedMethod = availableMethods.first;

    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final remainingAmount = totalAmount -
                tempPayments.fold(
                    0.0, (sum, p) => sum + (p['amount'] as num).toDouble());
            final paidAmount = totalAmount - remainingAmount;
            final progress = totalAmount > 0
                ? (paidAmount / totalAmount).clamp(0.0, 1.0)
                : 0.0;

            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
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
                            color:
                                AppColors.primaryBlueColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.call_split_rounded,
                              size: 20, color: AppColors.primaryBlueColor),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Split Payment",
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryTextColor)),
                              Text(
                                  "Total: ₹${totalAmount.toStringAsFixed(2)}",
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.mediumGrey)),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child:
                              Icon(Icons.close, color: AppColors.mediumGrey),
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
                                color: Colors.green.shade600)),
                        Text(
                            "Remaining: ₹${remainingAmount.toStringAsFixed(0)}",
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: remainingAmount > 0
                                    ? Colors.orange.shade600
                                    : Colors.green.shade600)),
                      ],
                    ),
                    SizedBox(height: 16),

                    // Payment method selection
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableMethods.map((method) {
                        final isMethodSelected =
                            selectedMethod == method;
                        return GestureDetector(
                          onTap: () => setDialogState(
                              () => selectedMethod = method),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isMethodSelected
                                  ? AppColors.primaryBlueColor
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(_getPaymentIcon(method),
                                    size: 16,
                                    color: isMethodSelected
                                        ? Colors.white
                                        : Colors.grey.shade600),
                                SizedBox(width: 6),
                                Text(method,
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: isMethodSelected
                                            ? Colors.white
                                            : Colors.grey.shade700)),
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
                          decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        prefixText: '₹ ',
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                                color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                                color: AppColors.primaryBlueColor,
                                width: 1.5)),
                      ),
                    ),
                    SizedBox(height: 10),

                    // Quick amount buttons
                    if (remainingAmount > 0)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildSplitQuickButton("Full",
                              remainingAmount, amountController,
                              setDialogState),
                          SizedBox(width: 8),
                          _buildSplitQuickButton("Half",
                              remainingAmount / 2, amountController,
                              setDialogState),
                        ],
                      ),
                    SizedBox(height: 14),

                    // Add button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final amount =
                              double.tryParse(amountController.text) ??
                                  0.0;
                          if (amount > 0) {
                            setDialogState(() {
                              tempPayments.add({
                                'paymentMethod': selectedMethod,
                                'amount': amount
                              });
                              amountController.clear();
                            });
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text("Add Payment",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600)),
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
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius:
                                      BorderRadius.circular(8)),
                              child: Row(
                                children: [
                                  Icon(
                                      _getPaymentIcon(
                                          payment['paymentMethod']),
                                      size: 16,
                                      color:
                                          AppColors.primaryBlueColor),
                                  SizedBox(width: 8),
                                  Expanded(
                                      child: Text(
                                          payment['paymentMethod'],
                                          style: TextStyle(
                                              fontSize: 13))),
                                  Text(
                                      "₹${(payment['amount'] as num).toStringAsFixed(0)}",
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors
                                              .primaryBlueColor)),
                                  SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => setDialogState(() =>
                                        tempPayments
                                            .removeAt(index)),
                                    child: Icon(Icons.close,
                                        size: 18,
                                        color:
                                            Colors.red.shade400),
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
                              width: 1.5),
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text("Done",
                            style: TextStyle(
                                color: AppColors.primaryBlueColor,
                                fontWeight: FontWeight.w600)),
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

    return Consumer<KotController>(
      builder: (context, controller, child) {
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

              // Generate KOT / Quick Bill Button
              Row(
                children: [
                 

                  // Generate KOT / Quick Bill Button
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (controller.totalItems == 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      color: Colors.white),
                                  const SizedBox(width: 10),
                                  const Text(
                                      'Please select at least one item'),
                                ],
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }
                        if (controller.isTableRequired && controller.selectedTable == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      color: Colors.white),
                                  const SizedBox(width: 10),
                                  const Text(
                                      'Please select a table for Dine In orders'),
                                ],
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }
                        if (!controller.isTableRequired) {
                          _onQuickBill(controller);
                        } else {
                          _onGenerateKot(controller);
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          vertical: isTablet ? 14 : height * 0.015,
                        ),
                        decoration: BoxDecoration(
                          color: !controller.isTableRequired
                              ? Colors.green.shade600
                              : AppColors.primaryBlueColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                !controller.isTableRequired
                                    ? Icons.receipt_rounded
                                    : Icons.receipt_long_rounded,
                                size: isTablet ? 20 : 18,
                                color: AppColors.whiteColor,
                              ),
                              SizedBox(height: 3),
                              AppText(
                                text: !controller.isTableRequired
                                    ? "Quick Bill"
                                    : "Generate KOT",
                                style: appTextStyle(
                                  isTablet ? 13 : 12,
                                  FontWeight.w600,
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
              ),

              SizedBox(height: isTablet ? 12 : height * 0.015),
            ],
          ),
        );
      },
    );
  }

  // ==================== GENERATE KOT ====================

  Future<void> _onGenerateKot(KotController controller) async {
     if (_isLoadingPrinters) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Printer settings still loading, please wait...')),
    );
    return;
  }
    // Resolve customer name
    String? customerName;
    if (_isWalkIn) {
      final walkInName = _walkInNameController.text.trim();
      customerName = walkInName.isNotEmpty ? walkInName : null;
    } else if (_selectedCustomerId != null) {
      final customerController = Provider.of<CustomerController>(
        context,
        listen: false,
      );
      final customers = customerController.allCustomers;
      final customer = customers
          .where((c) => (c as dynamic).id == _selectedCustomerId)
          .firstOrNull;
      if (customer != null) {
        customerName = (customer as dynamic).name;
      }
    }

    final response = await controller.generateKot(
      context: context,
      customerName: customerName,
    );

    if (response != null && mounted) {
      // Fetch KOT details using kotNo from the response
      final kotNo = response['kotNo'] as String?;
      if (kotNo != null) {
        final kotDetails = await controller.fetchKotByKotNo(
          context: context,
          kotNo: kotNo,
        );
        log('KOT Details for $kotNo: $kotDetails');

        // Check GeneralSettings for print preferences
        if (kotDetails != null && mounted) {
          // Inject tableName so the KOT receipt shows the name instead of number
          final tName = controller.selectedTableName;
          if (tName != null) kotDetails['tableName'] = tName;

          final gsController = Provider.of<GeneralSettingsController>(context, listen: false);
          final gsSettings = gsController.getGeneralSettings;
          final branchId = controller.selectedBranchId;

          bool shouldSendKotToKitchen = false;

          if (gsSettings.isNotEmpty) {
            final branchSettings = gsSettings.firstWhere(
              (s) => s.branchId == branchId,
              orElse: () => gsSettings.first,
            );
            shouldSendKotToKitchen = branchSettings.sendKotToKitchen ?? false;
          }

          // Print KOT receipt to kitchen printer based on setting
          if (shouldSendKotToKitchen) {
            try {
              await _printKotReceipt(kotDetails);
            } catch (e) {
              log('Error in KOT print flow: $e');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('KOT generated but print failed: $e'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            }
          }
        }
      }

      // Clear cart and navigate back to KOT screen on success
      controller.clearCart();
      controller.resetBillingState();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const KotScreen()),
          (route) => route.isFirst,
        );
      }
    }
  }

  // ==================== QUICK BILL ====================

  Future<void> _onQuickBill(KotController controller) async {
    // Validate payment method
    if (controller.selectedPaymentMethod.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 10),
              const Text('Please select a payment method'),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validate credit payment requires a customer
    if (controller.selectedPaymentMethod == 'Credit' &&
        (_isWalkIn || _selectedCustomerId == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Credit payment requires a customer. Please select a customer first.'),
              ),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 10),
              const Text('Please add split payment details'),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Cash validation
    if (controller.selectedPaymentMethod == 'Cash') {
      final generalSettingsController =
          Provider.of<GeneralSettingsController>(context, listen: false);
      final branchId = controller.selectedBranchId;
      final settings = generalSettingsController.getGeneralSettings.isNotEmpty
          ? generalSettingsController.getGeneralSettings.firstWhere(
              (s) => s.branchId == branchId,
              orElse: () =>
                  generalSettingsController.getGeneralSettings.first,
            )
          : null;
      final showCashReceived = settings?.showCashReceived ?? false;

      if (showCashReceived && controller.cashReceived <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 10),
                const Text('Please enter cash received amount'),
              ],
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (showCashReceived && controller.cashReceived < controller.totalAmount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 10),
                const Text('Cash received is less than total amount'),
              ],
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    // Resolve customer name
    String? customerName;
    if (_isWalkIn) {
      final walkInName = _walkInNameController.text.trim();
      customerName = walkInName.isNotEmpty ? walkInName : null;
    } else if (_selectedCustomerId != null) {
      final customerController = Provider.of<CustomerController>(
        context,
        listen: false,
      );
      final customers = customerController.allCustomers;
      final customer = customers
          .where((c) => (c as dynamic).id == _selectedCustomerId)
          .firstOrNull;
      if (customer != null) {
        customerName = (customer as dynamic).name;
      }
    }

    final response = await controller.quickBill(
      context: context,
      customerName: customerName,
    );

    if (response != null && mounted) {
      final kotNo = response['kotNo'] as String?;
      final billNo = response['billNo'] as String? ?? response['invoiceNumber'] as String?;
      final billCreatedAt = response['createdAt'] as String?;

      if (kotNo != null) {
        final kotDetails = await controller.fetchKotByKotNo(
          context: context,
          kotNo: kotNo,
        );
        log('Quick Bill KOT Details for $kotNo: $kotDetails');

        if (kotDetails != null && mounted) {
          // Inject tableName so the KOT receipt shows the name instead of number
          final tName = controller.selectedTableName;
          if (tName != null) kotDetails['tableName'] = tName;

          // Check GeneralSettings for print preferences
          final gsController = Provider.of<GeneralSettingsController>(context, listen: false);
          final gsSettings = gsController.getGeneralSettings;
          final branchId = controller.selectedBranchId;

          bool shouldSendKotToKitchen = false;
          bool shouldSendCashReceipt = true;

          if (gsSettings.isNotEmpty) {
            final branchSettings = gsSettings.firstWhere(
              (s) => s.branchId == branchId,
              orElse: () => gsSettings.first,
            );
            shouldSendKotToKitchen = branchSettings.sendKotToKitchen ?? false;
            shouldSendCashReceipt = branchSettings.sendCashReceipt ?? true;
          }

          // Print KOT to kitchen printers based on setting
          if (shouldSendKotToKitchen) {
            try {
              await _printKotReceipt(kotDetails);
            } catch (e) {
              log('Error in Quick Bill KOT print flow: $e');
            }
          }

          // Print cash receipt based on setting
          if (shouldSendCashReceipt) {
            try {
              await _printQuickBillCashReceipt(
                kotDetails: kotDetails,
                billNo: billNo,
                billCreatedAt: billCreatedAt,
                branchId: controller.selectedBranchId,
                paymentMethod: controller.selectedPaymentMethod,
              );
            } catch (e) {
              log('Error in Quick Bill cash receipt print: $e');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Quick Bill created but cash receipt print failed: $e'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            }
          }
        }
      }

      controller.clearCart();
      controller.resetBillingState();
      _cashReceivedController.clear();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const KotScreen()),
          (route) => route.isFirst,
        );
      }
    }
  }

// ==================== KOT THERMAL RECEIPT ====================

  // ✅ FIXED: Test printer connection helper
 
 Future<void> _printKotReceipt(Map<String, dynamic> kotDetails) async {
  final hasIpPrinters = _apiPrinters.isNotEmpty;
  final hasBluetooth = _kotBluetoothEnabled;

  // Nothing configured at all
  if (!hasIpPrinters && !hasBluetooth) {
    log('KOT Print: No KOT printers configured');
    if (mounted) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.print_disabled,
                  color: Colors.orange.shade700,
                  size: 24,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No KOT Printers Configured',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryTextColor,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Please configure KOT printers (IP or Bluetooth) in Printer Settings first.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.mediumGrey,
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'OK',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }
    return;
  }

  _printerErrors.clear();
  _printerSuccesses.clear();
  _failedApiPrinters.clear();

  // Get all KOT items from response
  List<Map<String, dynamic>> allItems = [];
  if (kotDetails['items'] is List) {
    allItems = (kotDetails['items'] as List).cast<Map<String, dynamic>>();
  }

  log('KOT Print: ${_apiPrinters.length} API printers, ${allItems.length} items');

  // Show checking printers dialog
  bool isPrinting = true;
  bool btFailed = false;
  bool printStarted = false;
  int retryCount = 0;
  const int maxDialogRetries = 1;

  if (!mounted) return;

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        // Start printing in background on first build only
        if (isPrinting && !printStarted) {
          printStarted = true;
          Future.microtask(() async {
            // Fetch KOT print count from GeneralSettings
            int kotPrintCount = 1;
            try {
              final gsController = context.read<GeneralSettingsController>();
              await gsController.fetchGeneralSettings(context: context);
              final gsSettings = gsController.getGeneralSettings;
              final branchId = context.read<KotController>().selectedBranchId;
              if (gsSettings.isNotEmpty) {
                final branchSettings = branchId != null
                    ? gsSettings.firstWhere((s) => s.branchId == branchId, orElse: () => gsSettings.first)
                    : gsSettings.first;
                kotPrintCount = branchSettings.kotReceiptPrintCount ?? 1;
              }
            } catch (e) {
              log('Error fetching print counts: $e');
            }

            for (int copy = 0; copy < kotPrintCount; copy++) {
              if (hasIpPrinters) {
                final activePrinters = _apiPrinters.where((p) => p.isActive == true).toList();
                final kotPrinters = activePrinters.where((p) => p.isKot == true).toList();
                final defaultPrinters = activePrinters.where((p) => p.isDefault == true).toList();
                final printAllPrinters = activePrinters.where((p) => p.isPrintAll == true).toList();
                final cashPrinters = activePrinters.where((p) => p.isCash == true).toList();

                final allKotCategoryIds = <int>{};
                for (final printer in kotPrinters) {
                  if (printer.assignedCategories != null) {
                    allKotCategoryIds.addAll(
                      printer.assignedCategories!.map((c) => c.categoryId).whereType<int>(),
                    );
                  }
                }

                for (final printer in kotPrinters) {
                  final assignedCategoryIds = printer.assignedCategories
                      ?.map((c) => c.categoryId)
                      .whereType<int>()
                      .toSet() ?? <int>{};

                  List<Map<String, dynamic>> itemsForPrinter;
                  if (assignedCategoryIds.isEmpty) {
                    itemsForPrinter = allItems;
                  } else {
                    itemsForPrinter = allItems.where((item) {
                      final itemCategoryId = item['categoryId'] as int?;
                      return itemCategoryId != null && assignedCategoryIds.contains(itemCategoryId);
                    }).toList();
                  }

                  log('KOT Print: KOT Printer "${printer.name}" categories=$assignedCategoryIds -> ${itemsForPrinter.length} items matched');
                  if (itemsForPrinter.isEmpty) continue;

                  final filteredKotDetails = Map<String, dynamic>.from(kotDetails);
                  filteredKotDetails['items'] = itemsForPrinter;
                  await _printToApiPrinter(printer: printer, kotDetails: filteredKotDetails);
                }

                for (final printer in defaultPrinters) {
                  List<Map<String, dynamic>> unassignedItems;
                  if (allKotCategoryIds.isEmpty) {
                    unassignedItems = allItems;
                  } else {
                    unassignedItems = allItems.where((item) {
                      final itemCategoryId = item['categoryId'] as int?;
                      return itemCategoryId == null || !allKotCategoryIds.contains(itemCategoryId);
                    }).toList();
                  }

                  log('KOT Print: Default Printer "${printer.name}" -> ${unassignedItems.length} unassigned items');
                  if (unassignedItems.isEmpty) continue;

                  final filteredKotDetails = Map<String, dynamic>.from(kotDetails);
                  filteredKotDetails['items'] = unassignedItems;
                  await _printToApiPrinter(printer: printer, kotDetails: filteredKotDetails);
                }

                for (final printer in printAllPrinters) {
                  log('KOT Print: Print All Printer "${printer.name}" -> ${allItems.length} items');
                  if (allItems.isEmpty) continue;
                  await _printToApiPrinter(printer: printer, kotDetails: kotDetails);
                }

                if (cashPrinters.isNotEmpty) {
                  log('KOT Print: ${cashPrinters.length} cash printer(s) skipped (not applicable for KOT)');
                }
              }

              if (hasBluetooth) {
                if (_thermalPrintService.isConnected) {
                  log('KOT printing to Bluetooth printer');
                  final result = await _thermalPrintService.printKotBluetooth(kotDetails, is80mm: _kotIs80mm);
                  if (result.success) {
                    _printerSuccesses.add('Bluetooth Printer: Print sent successfully${kotPrintCount > 1 ? " (copy ${copy + 1})" : ""}');
                  } else {
                    _printerErrors.add('Bluetooth Printer: ${result.message}');
                    btFailed = true;
                  }
                } else {
                  _printerErrors.add('Bluetooth Printer: Not connected');
                  btFailed = true;
                }
              }
            }

            if (dialogContext.mounted) {
              setDialogState(() {
                isPrinting = false;
              });
            }
          });
        }

        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isPrinting
                      ? AppColors.primaryBlueColor.withOpacity(0.1)
                      : (_printerSuccesses.isNotEmpty && _printerErrors.isEmpty
                          ? Colors.green.withValues(alpha: 0.1)
                          : Colors.orange.withValues(alpha: 0.1)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isPrinting
                      ? Icons.print_rounded
                      : (_printerSuccesses.isNotEmpty && _printerErrors.isEmpty ? Icons.check_circle : Icons.warning_rounded),
                  color: isPrinting
                      ? AppColors.primaryBlueColor
                      : (_printerSuccesses.isNotEmpty && _printerErrors.isEmpty ? Colors.green.shade700 : Colors.orange.shade700),
                  size: 24,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  isPrinting
                      ? 'Checking Printers...'
                      : (_printerSuccesses.isNotEmpty && _printerErrors.isEmpty ? 'Print Sent Successfully' : 'Print Status'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryTextColor,
                  ),
                ),
              ),
            ],
          ),
          content: isPrinting
              ? Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: AppColors.primaryBlueColor,
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Connecting to assigned printers...',
                        style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Please wait',
                        style: TextStyle(fontSize: 11, color: AppColors.mediumGrey.withOpacity(0.7)),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_printerSuccesses.isNotEmpty) ...[
                        Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green, size: 18),
                            SizedBox(width: 8),
                            Text('Successful', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.green.shade700)),
                          ],
                        ),
                        SizedBox(height: 8),
                        ..._printerSuccesses.map((message) {
                          return Container(
                            margin: EdgeInsets.only(bottom: 6),
                            padding: EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.check, color: Colors.green.shade700, size: 16),
                                SizedBox(width: 8),
                                Expanded(child: Text(message, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green.shade700))),
                              ],
                            ),
                          );
                        }),
                        if (_printerErrors.isNotEmpty) SizedBox(height: 16),
                      ],
                      if (_printerErrors.isNotEmpty) ...[
                        Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red, size: 18),
                            SizedBox(width: 8),
                            Text('Issues', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.red.shade700)),
                          ],
                        ),
                        SizedBox(height: 8),
                        ..._printerErrors.map((error) {
                          return Container(
                            margin: EdgeInsets.only(bottom: 6),
                            padding: EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.close, color: Colors.red.shade700, size: 16),
                                SizedBox(width: 8),
                                Expanded(child: Text(error, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.red.shade700))),
                              ],
                            ),
                          );
                        }),
                      ],
                      if (_printerSuccesses.isEmpty && _printerErrors.isEmpty) ...[
                        Center(
                          child: Text(
                            'No printers processed',
                            style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
          actions: isPrinting
              ? []
              : [
                  if (_printerErrors.isNotEmpty && retryCount < maxDialogRetries)
                    TextButton(
                      onPressed: () async {
                        setDialogState(() => isPrinting = true);

                        _printerErrors.clear();
                        _printerSuccesses.clear();
                        final retryPrinters = List<KotPrinterListResponseModel>.from(_failedApiPrinters);
                        _failedApiPrinters.clear();

                        for (final printer in retryPrinters) {
                          if (!mounted) break;
                          await _printToApiPrinter(printer: printer, kotDetails: kotDetails);
                        }

                        bool newBtFailed = false;
                        if (btFailed) {
                          if (_thermalPrintService.isConnected) {
                            final result = await _thermalPrintService.printKotBluetooth(kotDetails, is80mm: _kotIs80mm);
                            if (result.success) {
                              _printerSuccesses.add('Bluetooth Printer: Print sent successfully');
                            } else {
                              _printerErrors.add('Bluetooth Printer: ${result.message}');
                              newBtFailed = true;
                            }
                          } else {
                            _printerErrors.add('Bluetooth Printer: Not connected');
                            newBtFailed = true;
                          }
                        }

                        btFailed = newBtFailed;
                        retryCount++;
                        setDialogState(() {
                          isPrinting = false;
                        });
                      },
                      child: Text('Retry', style: TextStyle(color: AppColors.primaryBlueColor, fontWeight: FontWeight.w600)),
                    ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      'OK',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
        );
      },
    ),
  );
}

Future<void> _printToApiPrinter({
  required KotPrinterListResponseModel printer,
  required Map<String, dynamic> kotDetails,
}) async {
  final addressParts = (printer.address ?? '').split(':');
  final ip = addressParts.isNotEmpty ? addressParts[0] : '';
  final port = addressParts.length > 1 ? (int.tryParse(addressParts[1]) ?? 9100) : 9100;
  final name = printer.name ?? 'Unknown Printer';

  if (ip.isEmpty) {
    log('KOT Print: Invalid printer IP for $name');
    _printerErrors.add('$name: Invalid IP address');
    _failedApiPrinters.add(printer);
    return;
  }

  // Retry up to 3 times with a short delay between attempts
  const maxRetries = 3;
  PrintResult? lastResult;

  for (int attempt = 1; attempt <= maxRetries; attempt++) {
    try {
      log('KOT Print: Attempt $attempt/$maxRetries → $name at $ip:$port');

      lastResult = await _thermalPrintService.printKotToIP(
        ip: ip,
        port: port,
        kotData: kotDetails,
        is80mm: _kotIs80mm,
      );

      if (lastResult.success) {
        log('KOT Receipt sent to $name (attempt $attempt)');
        _printerSuccesses.add('$name: Print sent successfully');
        return; // Done — no more retries needed
      }

      log('KOT Print: Attempt $attempt failed for $name: ${lastResult.message}');
    } catch (e) {
      log('KOT Receipt print error on $name (attempt $attempt): $e');
      lastResult = PrintResult.error('$e');
    }

    // Wait before retrying (except after the last attempt)
    if (attempt < maxRetries) {
      await Future.delayed(const Duration(milliseconds: 800));
    }
  }

  // All retries exhausted
  final errorMsg = lastResult?.message ?? 'Unknown error';
  log('KOT Print: All $maxRetries attempts failed for $name: $errorMsg');
  _printerErrors.add('$name: $errorMsg');
  _failedApiPrinters.add(printer);
}


//   Future<PrintResult> printReceiptToIP({
//   required String ip,
//   required int port,
//   required ReceiptData receiptData,
//   required ReceiptTemplateModel template,
// }) async {
//   try {
//     log('🔌 Connecting to printer at $ip:$port...');
    
//     final socket = await Socket.connect(
//       ip,
//       port,
//       timeout: const Duration(seconds: 10),
//     );
    
//     log('✅ Connected to printer at $ip:$port');

//     final commands = _generateEscPosCommands(receiptData, template);
//     log('📝 Generated ${commands.length} bytes of print commands');

//     socket.add(commands);
//     await socket.flush();
//     log('📤 Sent print data to printer');

//     socket.destroy();
//     log('✅ Printer connection closed successfully');

//     return PrintResult(
//       success: true,
//       message: 'Successfully printed to $ip:$port',
//     );
    
//   } on SocketException catch (e) {
//     final errorMsg = 'Socket error: ${e.message}';
//     log('❌ $errorMsg');
//     return PrintResult(success: false, message: errorMsg);
    
//   } on TimeoutException catch (e) {
//     const errorMsg = 'Connection timeout - printer not responding';
//     log('❌ $errorMsg');
//     return PrintResult(success: false, message: errorMsg);
    
//   } catch (e) {
//     final errorMsg = 'Print error: $e';
//     log('❌ $errorMsg');
//     return PrintResult(success: false, message: errorMsg);
//   }
// }

  // ==================== QUICK BILL CASH RECEIPT PRINTING ====================

  Future<Map<String, int>> _fetchPrintCounts() async {
    try {
      final controller = context.read<GeneralSettingsController>();
      await controller.fetchGeneralSettings(context: context);
      final settings = controller.getGeneralSettings;
      final branchId = context.read<KotController>().selectedBranchId;
      if (settings.isNotEmpty && branchId != null) {
        final branchSettings = settings.firstWhere(
          (s) => s.branchId == branchId,
          orElse: () => settings.first,
        );
        return {
          'kotReceiptPrintCount': branchSettings.kotReceiptPrintCount ?? 1,
          'cashReceiptPrintCount': branchSettings.cashReceiptPrintCount ?? 1,
        };
      } else if (settings.isNotEmpty) {
        return {
          'kotReceiptPrintCount': settings.first.kotReceiptPrintCount ?? 1,
          'cashReceiptPrintCount': settings.first.cashReceiptPrintCount ?? 1,
        };
      }
    } catch (e) {
      log('Error fetching print counts: $e');
    }
    return {'kotReceiptPrintCount': 1, 'cashReceiptPrintCount': 1};
  }

  Future<ReceiptTemplateModel> _getReceiptTemplate() async {
    final controller = context.read<ReceiptTemplateController>();
    final settings = await controller.fetchSelectedTemplateSettings(
      context: context,
      showLoader: false,
    );

    ReceiptTemplateModel template;
    switch (settings?.templateId) {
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

    if (settings?.defaultSettings == null) return template;

    final api = settings!.defaultSettings!;
    final footer = api.footer;
    final cols = api.itemColumns;

    final apiHeader = api.header;

    return template.copyWith(
      showLogo: api.showLogo ?? template.showLogo,
      showQrCode: api.showQrCode ?? template.showQrCode,
      showBarcode: api.showBarcode ?? template.showBarcode,
      showMrp: api.showMrp ?? template.showMrp,
      showSavings: api.showSavings ?? template.showSavings,
      showTaxBreakdown: api.showTaxBreakdown ?? template.showTaxBreakdown,
      showAmountInWords: api.showAmountInWords ?? template.showAmountInWords,
      showCashReceived: api.showCashReceived ?? template.showCashReceived,
      showBalanceGiven: api.showBalanceGiven ?? template.showBalanceGiven,
      header: template.header.copyWith(
        showStoreName: apiHeader?.showStoreName ?? template.header.showStoreName,
        showStoreAddress: apiHeader?.showStoreAddress ?? template.header.showStoreAddress,
        showStorePhone: apiHeader?.showStorePhone ?? template.header.showStorePhone,
        showGstNumber: apiHeader?.showGstNumber ?? template.header.showGstNumber,
        showCustomerName: apiHeader?.showCustomerName ?? template.header.showCustomerName,
      ),
      itemConfig: template.itemConfig.copyWith(
        showHsn: cols?.showHsn ?? template.itemConfig.showHsn,
        showMrp: cols?.showMrp ?? api.showMrp ?? template.itemConfig.showMrp,
        showRate: cols?.showRate ?? template.itemConfig.showRate,
      ),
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

  Future<GetStoreDetails?> _getStoreDetails() async {
    try {
      final ctrl = Provider.of<CompanySettingsController>(
        context,
        listen: false,
      );
      if (ctrl.getStoreDetails.isNotEmpty) return ctrl.getStoreDetails.first;

      final api = ApiProvider();
      final storeId = await SecureStorage.getStoreId();
      if (storeId != null && storeId.isNotEmpty) {
        final resp = await api.get(
          '/api/StoreSetup/$storeId',
          requiresAuth: true,
        );
        if (resp != null) return GetStoreDetails.fromJson(resp);
      } else {
        final resp = await api.get('/api/StoreSetup', requiresAuth: true);
        final list = getStoreDetailsFromJson(jsonEncode(resp));
        if (list.isNotEmpty) return list.first;
      }
    } catch (e) {
      log('Cash Receipt: store details error: $e');
    }
    return null;
  }

  Future<Branch?> _getBranchDetails(int branchId) async {
    try {
      final resp = await ApiProvider().get('/api/Branch', requiresAuth: true);
      final data = getBranchDetailsFromJson(jsonEncode(resp));
      if (data.branches != null) {
        return data.branches!.firstWhere(
          (b) => b.id == branchId,
          orElse: () => data.branches!.first,
        );
      }
    } catch (e) {
      log('Cash Receipt: branch details error: $e');
    }
    return null;
  }

  ReceiptData _buildReceiptDataFromQuickBill({
    required Map<String, dynamic> kotDetails,
    GetStoreDetails? storeDetails,
    Branch? branchDetails,
    String? billNo,
    String? billCreatedAt,
    String? paymentMethod,
  }) {
    final itemsList = (kotDetails['items'] as List<dynamic>?) ?? [];
    final items = itemsList
        .where((item) =>
            (item['status'] as String?)?.toLowerCase() != 'cancelled')
        .toList();

    final invoiceNo = (kotDetails['invoiceNumber'] as String?) ??
        billNo ??
        (kotDetails['kotNo'] as String?) ??
        'N/A';
    final customerName =
        (kotDetails['customerName'] as String?)?.trim();
    final subtotal = (kotDetails['subtotal'] as num?)?.toDouble() ?? 0.0;
    final tax = (kotDetails['tax'] as num?)?.toDouble() ?? 0.0;
    final total = (kotDetails['total'] as num?)?.toDouble() ?? 0.0;

    final receiptItems = items.map((item) {
      final rate = (item['rate'] as num?)?.toDouble() ?? 0.0;
      final qty = (item['quantity'] as num?)?.toDouble() ?? 0.0;
      final amount =
          (item['amount'] as num?)?.toDouble() ?? (rate * qty);
      final taxPercent = (item['taxPercent'] as num?)?.toDouble() ?? 0.0;
      final taxAmount = (item['tax'] as num?)?.toDouble() ?? 0.0;
      final discountPercent =
          (item['discountPercent'] as num?)?.toDouble() ?? 0.0;

      String name = (item['itemName'] as String?) ?? 'Unknown Item';
      final variantName = item['variantName'] as String?;
      if (variantName != null && variantName.isNotEmpty) {
        name = '$name ($variantName)';
      }
      return ReceiptItemData(
        name: name,
        quantity: qty,
        mrp: rate,
        rate: rate,
        amount: amount,
        discountPercent: discountPercent,
        discountAmount: 0.0,
        taxPercent: taxPercent,
        taxAmount: taxAmount,
        savings: 0.0,
        note: item['note'] as String?,
      );
    }).toList();

    final discountAmount = items.fold(0.0, (sum, item) {
      final quantity = (item['quantity'] as num?)?.toDouble() ?? 0.0;
      final rate = (item['rate'] as num?)?.toDouble() ?? 0.0;
      final dp = (item['discountPercent'] as num?)?.toDouble() ?? 0.0;
      if (dp > 0) return sum + ((rate * quantity) * (dp / 100));
      return sum;
    });

    DateTime kotDate;
    if (billCreatedAt != null) {
      try {
        kotDate = DateTime.parse(billCreatedAt);
      } catch (_) {
        kotDate = DateTime.now();
      }
    } else {
      kotDate = DateTime.now();
    }

    final storeName = storeDetails?.storeName ?? 'Store';
    final storePhone = storeDetails?.phone;
    final storeEmail = storeDetails?.email;
    final storeGstin = storeDetails?.gstin;

    String? fullAddress;
    if (branchDetails != null) {
      final parts = <String>[];
      if (branchDetails.address?.isNotEmpty == true)
        parts.add(branchDetails.address!);
      if (branchDetails.city?.isNotEmpty == true)
        parts.add(branchDetails.city!);
      if (branchDetails.state?.isNotEmpty == true)
        parts.add(branchDetails.state!);
      if (branchDetails.pincode?.isNotEmpty == true)
        parts.add(branchDetails.pincode!);
      fullAddress = parts.join(', ');
    }

    String? logoPath;
    final storeLogo = storeDetails?.logo;
    if (storeLogo != null && storeLogo.isNotEmpty) {
      if (storeLogo.startsWith('http://') ||
          storeLogo.startsWith('https://')) {
        logoPath = storeLogo;
      } else if (storeLogo.startsWith('assets/') || storeLogo.startsWith('/')) {
        logoPath = storeLogo;
      } else {
        logoPath = '${ApiEndpoint.baseUrl}$storeLogo';
      }
    }

    final qrCodeData =
        'upi://pay?pa=store@upi&pn=${Uri.encodeComponent(storeName)}&am=${total.toStringAsFixed(2)}&tn=$invoiceNo';

    final orderTypeName = kotDetails['orderTypeName'] as String? ?? '';

    return ReceiptData(
      storeName: storeName,
      storeAddress: fullAddress,
      storePhone: storePhone,
      storeEmail: storeEmail,
      gstNumber: storeGstin,
      logoPath: logoPath,
      invoiceNumber: invoiceNo,
      invoiceDate: kotDate,
      customerName: customerName,
      items: receiptItems,
      subtotal: subtotal,
      totalMrp: subtotal,
      totalSavings: 0.0,
      discountAmount: discountAmount,
      invoiceDiscountAmount: 0.0,
      invoiceDiscountPercent: 0.0,
      taxAmount: tax,
      total: total,
      paymentMethod: paymentMethod ?? (kotDetails['paymentMethod'] as String?) ?? '',
      orderType: orderTypeName.isNotEmpty ? orderTypeName : null,
      qrCodeData: qrCodeData,
      barcodeData: invoiceNo,
      customMessage: 'Thank you for shopping with us!',
    );
  }

  Future<void> _printQuickBillCashReceipt({
    required Map<String, dynamic> kotDetails,
    String? billNo,
    String? billCreatedAt,
    int? branchId,
    String? paymentMethod,
  }) async {
    final cashPrinters = _apiPrinters
        .where((p) => p.isActive == true && p.isCash == true)
        .toList();

    final hasCashIpPrinters = cashPrinters.isNotEmpty;
    final hasBluetooth = _kotBluetoothEnabled;

    if (!hasCashIpPrinters && !hasBluetooth) {
      log('Cash Receipt: No cash-type printers configured, skipping');
      return;
    }
    if (!mounted) return;

    ReceiptData? receiptData;
    ReceiptTemplateModel? template;
    String? prepareError;

    try {
      template = await _getReceiptTemplate();

      final storeDetails = await _getStoreDetails();
      final branchDetails = branchId != null
          ? await _getBranchDetails(branchId)
          : null;

      receiptData = _buildReceiptDataFromQuickBill(
        kotDetails: kotDetails,
        storeDetails: storeDetails,
        branchDetails: branchDetails,
        billNo: billNo,
        billCreatedAt: billCreatedAt,
        paymentMethod: paymentMethod,
      );
    } catch (e) {
      log('Cash Receipt: Error preparing data: $e');
      prepareError = e.toString();
    }

    if (receiptData == null || template == null || !mounted) {
      if (prepareError != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to prepare cash receipt: $prepareError'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final List<String> printerErrors = [];
    final List<String> printerSuccesses = [];
    final List<KotPrinterListResponseModel> failedPrinters = [];
    bool isPrinting = true;
    bool btFailed = false;
    bool printStarted = false;
    int retryCount = 0;
    const int maxDialogRetries = 3;

    final ReceiptData finalReceiptData = receiptData;
    final ReceiptTemplateModel finalTemplate = template;

    Future<void> printToSingleCashPrinter(
        KotPrinterListResponseModel printer) async {
      final addressParts = (printer.address ?? '').split(':');
      final ip = addressParts.isNotEmpty ? addressParts[0] : '';
      final port = addressParts.length > 1
          ? (int.tryParse(addressParts[1]) ?? 9100)
          : 9100;
      final name = printer.name ?? 'Unknown Printer';

      if (ip.isEmpty) {
        printerErrors.add('$name: Invalid IP address');
        failedPrinters.add(printer);
        return;
      }

      try {
        final result = await _thermalPrintService.printReceiptToIP(
          ip: ip,
          port: port,
          receiptData: finalReceiptData,
          template: finalTemplate,
        );
        if (result.success) {
          printerSuccesses.add('$name: Print sent successfully');
        } else {
          printerErrors.add('$name: ${result.message}');
          failedPrinters.add(printer);
        }
      } catch (e) {
        printerErrors.add('$name: $e');
        failedPrinters.add(printer);
      }
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (isPrinting && !printStarted) {
            printStarted = true;
            Future.microtask(() async {
              final printCounts = await _fetchPrintCounts();
              final cashPrintCount = printCounts['cashReceiptPrintCount'] ?? 1;

              for (int copy = 0; copy < cashPrintCount; copy++) {
                for (final printer in cashPrinters) {
                  await printToSingleCashPrinter(printer);
                }

                if (hasBluetooth) {
                  if (_thermalPrintService.isConnected) {
                    try {
                      final result =
                          await _thermalPrintService.printReceipt(
                        receiptData: finalReceiptData,
                        template: finalTemplate,
                      );
                      if (result.success) {
                        printerSuccesses.add(
                            'Bluetooth Printer: Print sent successfully${cashPrintCount > 1 ? " (copy ${copy + 1})" : ""}');
                      } else {
                        printerErrors
                            .add('Bluetooth Printer: ${result.message}');
                        btFailed = true;
                      }
                    } catch (e) {
                      printerErrors.add('Bluetooth Printer: $e');
                      btFailed = true;
                    }
                  } else {
                    printerErrors.add('Bluetooth Printer: Not connected');
                    btFailed = true;
                  }
                }
              }

              if (dialogContext.mounted) {
                setDialogState(() {
                  isPrinting = false;
                });
              }
            });
          }

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isPrinting
                        ? AppColors.primaryBlueColor.withOpacity(0.1)
                        : (printerErrors.isEmpty
                            ? Colors.green.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isPrinting
                        ? Icons.print_rounded
                        : (printerErrors.isEmpty
                            ? Icons.check_circle
                            : Icons.warning_rounded),
                    color: isPrinting
                        ? AppColors.primaryBlueColor
                        : (printerErrors.isEmpty
                            ? Colors.green.shade700
                            : Colors.orange.shade700),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isPrinting
                        ? 'Printing Cash Receipt...'
                        : (printerErrors.isEmpty
                            ? 'Receipt Printed Successfully'
                            : 'Print Status'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            content: isPrinting
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Connecting to cash printers...',
                          style: TextStyle(
                              fontSize: 13,
                              color: AppColors.mediumGrey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sending cash receipt to assigned printers',
                          style: TextStyle(
                            fontSize: 11,
                            color:
                                AppColors.mediumGrey.withOpacity(0.7),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (printerSuccesses.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.check_circle,
                                  color: Colors.green, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Successful',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...printerSuccesses.map((message) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius:
                                    BorderRadius.circular(8),
                                border: Border.all(
                                    color: Colors.green.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.check,
                                      color: Colors.green.shade700,
                                      size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      message,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color:
                                            Colors.green.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          if (printerErrors.isNotEmpty)
                            const SizedBox(height: 16),
                        ],
                        if (printerErrors.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.error_outline,
                                  color: Colors.red, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Issues',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...printerErrors.map((error) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius:
                                    BorderRadius.circular(8),
                                border: Border.all(
                                    color: Colors.red.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.close,
                                      color: Colors.red.shade700,
                                      size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      error,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.red.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                        if (printerSuccesses.isEmpty &&
                            printerErrors.isEmpty) ...[
                          Center(
                            child: Text(
                              'No printers processed',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.mediumGrey),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
            actions: isPrinting
                ? []
                : [
                    if (printerErrors.isNotEmpty &&
                        retryCount < maxDialogRetries)
                      TextButton(
                        onPressed: () async {
                          setDialogState(() {
                            isPrinting = true;
                          });

                          printerErrors.clear();
                          printerSuccesses.clear();
                          final retryList =
                              List<KotPrinterListResponseModel>.from(
                                  failedPrinters);
                          failedPrinters.clear();

                          for (final printer in retryList) {
                            await printToSingleCashPrinter(printer);
                          }

                          bool newBtFailed = false;
                          if (btFailed) {
                            if (_thermalPrintService.isConnected) {
                              try {
                                final result =
                                    await _thermalPrintService
                                        .printReceipt(
                                  receiptData: finalReceiptData,
                                  template: finalTemplate,
                                );
                                if (result.success) {
                                  printerSuccesses.add(
                                      'Bluetooth Printer: Print sent successfully');
                                } else {
                                  printerErrors.add(
                                      'Bluetooth Printer: ${result.message}');
                                  newBtFailed = true;
                                }
                              } catch (e) {
                                printerErrors
                                    .add('Bluetooth Printer: $e');
                                newBtFailed = true;
                              }
                            } else {
                              printerErrors.add(
                                  'Bluetooth Printer: Not connected');
                              newBtFailed = true;
                            }
                          }

                          btFailed = newBtFailed;
                          retryCount++;
                          if (dialogContext.mounted) {
                            setDialogState(() {
                              isPrinting = false;
                            });
                          }
                        },
                        child: Text(
                          'Retry',
                          style: TextStyle(
                            color: AppColors.primaryBlueColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ElevatedButton(
                      onPressed: () =>
                          Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'OK',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
          );
        },
      ),
    );
  }
}