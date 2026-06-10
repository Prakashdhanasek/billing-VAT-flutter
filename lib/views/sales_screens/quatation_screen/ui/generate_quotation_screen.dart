import 'dart:convert';

import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/controller/quatation_controller.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_customers_request_model.dart';
import 'package:accounting_flutter/model/request_model/quatation_request_model.dart'
    as quotation_model;
import 'package:accounting_flutter/model/request_model/master_request_model/add_pos_sales_request_model.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/ui/add_quotation_screen.dart';
import 'package:accounting_flutter/widgets/dashed_line_widget.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/quotation_dao.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:developer';

class GenerateQuotationScreen extends StatefulWidget {
  final int? branchId;
  final bool isConvertToSale;
  final bool isEditQuotation;

  const GenerateQuotationScreen({
    super.key,
    this.branchId,
    this.isConvertToSale = false,
    this.isEditQuotation = false,
  });

  @override
  State<GenerateQuotationScreen> createState() =>
      _GenerateQuotationScreenState();
}

class _GenerateQuotationScreenState extends State<GenerateQuotationScreen> {
  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  final FocusNode _customerFocusNode = FocusNode();
  bool _showCustomerDropdown = false;

  // Serial number selection state (for convert-to-sale)
  final Map<int, bool> _serialExpanded = {};
  final Map<int, String> _serialSearchQuery = {};
  final Map<int, TextEditingController> _serialSearchControllers = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final customerController =
          Provider.of<CustomerController>(context, listen: false);
      if (customerController.allCustomers.isEmpty) {
        customerController.getCustomers(context: context);
      }

      // Pre-populate customer name if already set (e.g. convert to sale flow)
      final quatationController =
          Provider.of<QuatationController>(context, listen: false);
      if (quatationController.selectedCustomer != null &&
          quatationController.selectedCustomer!.isNotEmpty) {
        _customerController.text = quatationController.selectedCustomer!;
      }
    });
  }

  @override
  void dispose() {
    _customerController.dispose();
    _remarksController.dispose();
    _customerFocusNode.dispose();
    for (final c in _serialSearchControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _getImageUrl(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return '';
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }
    if (imageUrl.startsWith('/data/') || imageUrl.startsWith('/storage/') ||
        imageUrl.contains('/cache/') || imageUrl.contains('/app_flutter/')) {
      return imageUrl;
    }
    if (imageUrl.startsWith('/')) {
      return '${ApiEndpoint.baseUrl}$imageUrl';
    }
    return '${ApiEndpoint.baseUrl}/$imageUrl';
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final isLandscape = width > height;

    return Consumer<QuatationController>(
      builder: (context, controller, _) {
        final cartItems = controller.quotationCart.values.toList();
        final subtotal = controller.getCartSubtotal();
        final taxAmount = controller.getCartTotalTax();
        final total = controller.totalQuotationAmount;

        return Scaffold(
          appBar:
              CustomAppBar(title: widget.isConvertToSale ? "Convert to Sale" : widget.isEditQuotation ? "Edit Quotation" : "Quotation Summary", centerTitle: true),
          bottomNavigationBar: _buildBottomBar(
            width,
            height,
            controller,
            subtotal,
            taxAmount,
            total,
          ),
          body: cartItems.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 64,
                        color: Colors.grey.shade300,
                      ),
                      SizedBox(height: 16),
                      AppText(
                        text: "No items in quotation",
                        style: appTextStyle(
                          16,
                          FontWeight.w500,
                          AppColors.hintTextColor,
                        ),
                      ),
                    ],
                  ),
                )
              : GestureDetector(
                  onTap: () {
                    if (_showCustomerDropdown) {
                      setState(() => _showCustomerDropdown = false);
                    }
                    FocusScope.of(context).unfocus();
                  },
                  child: isTablet && isLandscape
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left column: Customer + Remarks + Summary
                            Expanded(
                              flex: 5,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildCustomerSection(width, height, controller),
                                    const SizedBox(height: 20),
                                    _buildRemarksSection(controller, isTablet),
                                    const SizedBox(height: 20),
                                    _buildSummarySection(subtotal, taxAmount, total, isTablet),
                                    const SizedBox(height: 20),
                                  ],
                                ),
                              ),
                            ),
                            const VerticalDivider(width: 1),
                            // Right column: Cart Items
                            Expanded(
                              flex: 5,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildCartItemsSection(controller, width, height, isTablet),
                                    const SizedBox(height: 20),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : SingleChildScrollView(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: isTablet ? 20 : height * 0.015,
                              horizontal: isTablet ? 24 : width * 0.04,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Customer Selector Section
                                _buildCustomerSection(width, height, controller),

                                SizedBox(height: isTablet ? 20 : height * 0.02),

                                // Cart Items Section
                                _buildCartItemsSection(
                                    controller, width, height, isTablet),

                                SizedBox(height: isTablet ? 20 : height * 0.02),

                                // Remarks Section
                                _buildRemarksSection(controller, isTablet),

                                SizedBox(height: isTablet ? 20 : height * 0.02),

                                // Summary Section
                                _buildSummarySection(
                                    subtotal, taxAmount, total, isTablet),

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

  // ===== CUSTOMER SECTION =====
  Widget _buildCustomerSection(
      double width, double height, QuatationController controller) {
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
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.person_rounded,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
              ),
              const SizedBox(width: 10),
              RichText(
                text: TextSpan(
                  text: 'Customer ',
                  style: appTextStyle(
                    15,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                  children: [
                    TextSpan(
                      text: '*',
                      style: appTextStyle(15, FontWeight.w700, Colors.red),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (controller.selectedCustomer != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle,
                          size: 14, color: AppColors.primaryBlueColor),
                      const SizedBox(width: 4),
                      Text(
                        'Selected',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryBlueColor,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildCustomerDropdown(width, height, controller),
              ),
              const SizedBox(width: 10),
              _buildQuickAddCustomerButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerDropdown(
      double width, double height, QuatationController controller) {
    return Consumer<CustomerController>(
      builder: (context, customerController, _) {
        final allCustomers = customerController.allCustomers
            .where((c) => c.name != null && c.name!.isNotEmpty)
            .toList();
        final filteredCustomers = _customerController.text.isEmpty
            ? allCustomers
            : allCustomers
                .where((c) => c.name!
                    .toLowerCase()
                    .contains(_customerController.text.toLowerCase()))
                .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: controller.selectedCustomer != null
                      ? AppColors.primaryBlueColor
                      : Colors.grey[300]!,
                ),
              ),
              child: TextField(
                controller: _customerController,
                focusNode: _customerFocusNode,
                style: appTextStyle(
                    13, FontWeight.w500, AppColors.primaryTextColor),
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded,
                      color: controller.selectedCustomer != null
                          ? AppColors.primaryBlueColor
                          : AppColors.mediumGrey,
                      size: 20),
                  suffixIcon: controller.selectedCustomer != null
                      ? IconButton(
                          icon: Icon(Icons.clear,
                              color: AppColors.mediumGrey, size: 18),
                          onPressed: () {
                            setState(() {
                              controller.setSelectedCustomer(null,
                                  customerId: null);
                              _customerController.clear();
                              _showCustomerDropdown = false;
                            });
                          },
                        )
                      : Icon(Icons.arrow_drop_down,
                          color: AppColors.mediumGrey, size: 20),
                  hintText: 'Search and select customer',
                  hintStyle: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  border: InputBorder.none,
                ),
                onTap: () {
                  setState(() => _showCustomerDropdown = true);
                },
                onChanged: (value) {
                  setState(() {
                    _showCustomerDropdown = true;
                    if (controller.selectedCustomer != null) {
                      controller.setSelectedCustomer(null, customerId: null);
                    }
                  });
                },
              ),
            ),
            if (_showCustomerDropdown && filteredCustomers.isNotEmpty)
              Container(
                constraints: const BoxConstraints(maxHeight: 180),
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey[300]!),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: filteredCustomers.length,
                  separatorBuilder: (context, index) =>
                      Divider(height: 1, color: AppColors.lightGrey),
                  itemBuilder: (context, index) {
                    final customer = filteredCustomers[index];
                    return InkWell(
                      onTap: () {
                        setState(() {
                          controller.setSelectedCustomer(customer.name,
                              customerId: customer.id);
                          if (customer.branchId != null) {
                            controller.setSelectedBranch(customer.branchId);
                          }
                          _customerController.text = customer.name ?? '';
                          _showCustomerDropdown = false;
                        });
                        _customerFocusNode.unfocus();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: customer.name ?? '',
                              style: appTextStyle(13, FontWeight.w600,
                                  AppColors.primaryTextColor),
                            ),
                            if (customer.email != null &&
                                customer.email!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: AppText(
                                  text: customer.email ?? '',
                                  style: appTextStyle(
                                      11, FontWeight.w400, AppColors.mediumGrey),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  // ===== QUICK ADD CUSTOMER BUTTON =====
  Widget _buildQuickAddCustomerButton() {
    return GestureDetector(
      onTap: () => _showQuickAddCustomerDialog(),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.primaryBlueColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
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
                padding: const EdgeInsets.all(8),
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
              const SizedBox(width: 12),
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
                    const SizedBox(height: 6),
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
                        contentPadding: const EdgeInsets.symmetric(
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
                const SizedBox(height: 16),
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
                    const SizedBox(height: 6),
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
                        contentPadding: const EdgeInsets.symmetric(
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
    final quatationController = Provider.of<QuatationController>(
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
      branchId: quatationController.selectedBranchId ?? widget.branchId ?? 0,
    );

    await customerController.addCustomer(
      context: context,
      customerData: customerData,
    );

    // Find the newly added customer and select them
    if (mounted) {
      final customers = customerController.allCustomers;
      final newCustomer = customers.where((c) {
        return c.mobileNumber == mobileNumber && c.name == name;
      }).firstOrNull;

      if (newCustomer != null) {
        setState(() {
          quatationController.setSelectedCustomer(
            newCustomer.name,
            customerId: newCustomer.id,
          );
          if (newCustomer.branchId != null) {
            quatationController.setSelectedBranch(newCustomer.branchId);
          }
          _customerController.text = newCustomer.name ?? '';
          _showCustomerDropdown = false;
        });
      }
    }
  }

  // ===== CART ITEMS SECTION (POS Sales Style) =====
  Widget _buildCartItemsSection(QuatationController controller, double width,
      double height, bool isTablet) {
    final cartItems = controller.quotationCart.values.toList();
    double buttonSize = height < 600 ? 28 : 32;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.hintTextColor.withOpacity(0.4),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.04,
              vertical: height * 0.015,
            ),
            color: AppColors.whiteColor,
            child: Row(
              children: [
                AppText(
                  text: "Description",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const Spacer(),
                AppText(
                  text: "Quantity",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: AppColors.hintTextColor),

          // Cart Items List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cartItems.length,
            separatorBuilder: (context, index) => Padding(
              padding: EdgeInsets.symmetric(horizontal: width * 0.04),
              child: CustomPaint(
                size: const Size(double.infinity, 1),
                painter: DashedLinePainter(color: Colors.grey[300]!),
              ),
            ),
            itemBuilder: (context, index) {
              final item = cartItems[index];
              // Show gstInSalesRate (GST-inclusive) for billing display
              final double price = item.gstInSalesRate > 0 ? item.gstInSalesRate : item.rate;
              final double quantity = item.quantity;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.04,
                  vertical: height * 0.015,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Item Number & Name & Editable Price
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AppText(
                                text: "${index + 1}.",
                                style: appTextStyle(
                                  13,
                                  FontWeight.w600,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                              SizedBox(width: width * 0.02),
                              Expanded(
                                child: AppText(
                                  text: item.itemName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: appTextStyle(
                                    12,
                                    FontWeight.w600,
                                    AppColors.primaryTextColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: height * 0.005),
                          // Editable Price Field
                          Padding(
                            padding: EdgeInsets.only(left: width * 0.04),
                            child: SizedBox(
                              width: width * 0.25,
                              height: height * 0.035,
                              child: TextFormField(
                                key: ValueKey('price_${item.cartId}'),
                                initialValue: price.toStringAsFixed(0),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: InputDecoration(
                                  hintText: '0',
                                  prefixText: '₹',
                                  prefixStyle: appTextStyle(
                                    12,
                                    FontWeight.w600,
                                    AppColors.primaryBlueColor,
                                  ),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: width * 0.02,
                                    vertical: height * 0.008,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(6),
                                    borderSide: BorderSide(
                                      color: AppColors.primaryBlueColor,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(6),
                                    borderSide: BorderSide(
                                      color: AppColors.primaryBlueColor,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(6),
                                    borderSide: BorderSide(
                                      color: AppColors.primaryBlueColor,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                style: appTextStyle(
                                  12,
                                  FontWeight.w600,
                                  AppColors.primaryBlueColor,
                                ),
                                onChanged: (value) {
                                  final newBasePrice =
                                      double.tryParse(value) ?? 0.0;
                                  if (newBasePrice > 0) {
                                    // Convert base rate to inclusive for storage
                                    final inclusivePrice = item.tax > 0
                                        ? newBasePrice * (1 + item.tax / 100)
                                        : newBasePrice;
                                    controller.updateCartItemRate(
                                      cartId: item.cartId,
                                      newRate: inclusivePrice,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Quantity Controls & Delete
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Minus Button
                          GestureDetector(
                            onTap: () => controller
                                .removeFromQuotationCart(item.cartId),
                            child: Container(
                              height: buttonSize,
                              width: buttonSize,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppColors.hintTextColor,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.2),
                                    spreadRadius: 1,
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.remove,
                                color: Colors.blue,
                                size: buttonSize * 0.6,
                              ),
                            ),
                          ),

                          // Quantity Display
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: width * 0.03,
                            ),
                            height: buttonSize,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.hintTextColor,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.2),
                                  spreadRadius: 1,
                                  blurRadius: 2,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Center(
                              child: AppText(
                                text: quantity % 1 == 0
                                    ? quantity.toInt().toString()
                                    : quantity.toStringAsFixed(2),
                                style: appTextStyle(
                                  12,
                                  FontWeight.w600,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                            ),
                          ),

                          // Plus Button
                          GestureDetector(
                            onTap: () => controller.setQuotationItemQuantity(
                              item.cartId,
                              item.quantity + 1,
                            ),
                            child: Container(
                              height: buttonSize,
                              width: buttonSize,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppColors.hintTextColor,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.2),
                                    spreadRadius: 1,
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.add,
                                color: Colors.blue,
                                size: buttonSize * 0.6,
                              ),
                            ),
                          ),

                          const SizedBox(width: 4),

                          // Delete Button
                          GestureDetector(
                            onTap: () => controller
                                .removeCartItemCompletely(item.cartId),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.red[50],
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.red[300]!),
                              ),
                              child: Image.asset(
                                AppAssets.delete,
                                cacheHeight: 23,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Serial Number Selection (only in convert-to-sale mode for serial-tracked items)
              if (widget.isConvertToSale && item.serialNumberAvailable && item.availableSerialNumbers.isNotEmpty)
                _buildSerialNumberSelection(controller, item, width, height),
                ],
              );
            },
          ),

          SizedBox(height: height * 0.012),

          // Add More Items Button
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddQuotationScreen(isFromEdit: true),
                ),
              );
            },
            child: Container(
              margin: EdgeInsets.symmetric(
                horizontal: width * 0.04,
                vertical: height * 0.008,
              ),
              padding: EdgeInsets.symmetric(vertical: height * 0.015),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryBlueColor,
                  style: BorderStyle.solid,
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primaryBlueColor,
                    size: 20,
                  ),
                  SizedBox(width: width * 0.02),
                  AppText(
                    text: "Add More Items",
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: height * 0.008),
        ],
      ),
    );
  }

  // ===== SERIAL NUMBER SELECTION WIDGET =====
  Widget _buildSerialNumberSelection(
    QuatationController controller,
    QuotationCartItem item,
    double width,
    double height,
  ) {
    final cartKey = item.cartId;
    final availableSerials = item.availableSerialNumbers;
    final selectedSerials = item.selectedSerialNumbers;
    final requiredQty = item.quantity.toInt().clamp(0, 999);
    final expanded = _serialExpanded[cartKey] ?? false;
    final searchQuery = _serialSearchQuery[cartKey] ?? '';
    final filteredSerials = searchQuery.isEmpty
        ? availableSerials
        : availableSerials
            .where((s) => s.toLowerCase().contains(searchQuery.toLowerCase()))
            .toList();

    return Padding(
      padding: EdgeInsets.only(
        left: width * 0.04,
        right: width * 0.04,
        bottom: height * 0.01,
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row - tap to expand/collapse
            InkWell(
              onTap: () {
                setState(() {
                  _serialExpanded[cartKey] = !expanded;
                  if (expanded) {
                    _serialSearchQuery.remove(cartKey);
                    _serialSearchControllers[cartKey]?.clear();
                  }
                });
              },
              child: Row(
                children: [
                  Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 16,
                    color: AppColors.primaryBlueColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Serial Numbers',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selectedSerials.length == requiredQty
                          ? Colors.green.shade50
                          : Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${selectedSerials.length}/$requiredQty',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selectedSerials.length == requiredQty
                            ? Colors.green.shade700
                            : Colors.orange.shade700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primaryBlueColor,
                    size: 20,
                  ),
                ],
              ),
            ),
            // Expanded content: search + chips
            if (expanded) ...[
              const SizedBox(height: 8),
              // Search field
              SizedBox(
                height: 36,
                child: TextField(
                  controller: _serialSearchControllers.putIfAbsent(
                    cartKey,
                    () => TextEditingController(),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _serialSearchQuery[cartKey] = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search serial number...',
                    hintStyle: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      size: 16,
                      color: Colors.grey.shade500,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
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
                    filled: true,
                    fillColor: Colors.white,
                    suffixIcon: searchQuery.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              setState(() {
                                _serialSearchQuery.remove(cartKey);
                                _serialSearchControllers[cartKey]?.clear();
                              });
                            },
                            child: Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.grey.shade500,
                            ),
                          )
                        : null,
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 8),
              // Serial number chips
              if (availableSerials.isEmpty)
                Text(
                  'No serial numbers available for this item',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.red.shade600,
                  ),
                )
              else if (filteredSerials.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'No serial numbers match "$searchQuery"',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: filteredSerials.map((serial) {
                    final isSelected = selectedSerials.contains(serial);
                    return GestureDetector(
                      onTap: () {
                        final next = List<String>.from(selectedSerials);
                        if (isSelected) {
                          next.remove(serial);
                        } else {
                          if (next.length >= requiredQty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Only $requiredQty serial number(s) can be selected',
                                ),
                                backgroundColor: Colors.orange,
                              ),
                            );
                            return;
                          }
                          next.add(serial);
                        }
                        controller.updateCartItemSerialNumbers(
                            item.cartId, next);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryBlueColor.withOpacity(0.12)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryBlueColor
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked,
                              size: 14,
                              color: isSelected
                                  ? AppColors.primaryBlueColor
                                  : Colors.grey.shade500,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              serial,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ],
        ),
      ),
    );
  }

  // ===== REMARKS SECTION =====
  Widget _buildRemarksSection(
      QuatationController controller, bool isTablet) {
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
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.note_alt_rounded,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
              ),
              const SizedBox(width: 10),
              AppText(
                text: 'Remarks (Optional)',
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _remarksController,
            maxLines: 3,
            style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
            decoration: InputDecoration(
              hintText: 'Add any notes or remarks...',
              hintStyle:
                  appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: AppColors.primaryBlueColor),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onChanged: (value) => controller.setRemarks(value),
          ),
        ],
      ),
    );
  }

  // ===== SUMMARY SECTION =====
  Widget _buildSummarySection(
      double subtotal, double taxAmount, double total, bool isTablet) {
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
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
              ),
              const SizedBox(width: 10),
              AppText(
                text: 'Summary',
                style: appTextStyle(
                  15,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildSummaryRow('Subtotal', '₹${subtotal.toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _buildSummaryRow('Tax', '₹${taxAmount.toStringAsFixed(2)}'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: Colors.grey.shade200),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryTextColor,
                ),
              ),
              Text(
                '₹${total.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryBlueColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1D26),
          ),
        ),
      ],
    );
  }

  // ===== BOTTOM BAR =====
  Widget _buildBottomBar(
    double width,
    double height,
    QuatationController controller,
    double subtotal,
    double taxAmount,
    double total,
  ) {
    final canCreate = controller.totalCartItems > 0 &&
        controller.selectedCustomer != null &&
        controller.selectedBranchId != null;

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            offset: const Offset(0, -2),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        vertical: height * 0.02,
        horizontal: width * 0.05,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Items & Total Row
          Row(
            children: [
              AppText(
                text: "Items:",
                style: appTextStyle(
                    15, FontWeight.w600, AppColors.primaryTextColor),
              ),
              SizedBox(width: width * 0.01),
              AppText(
                text: controller.totalCartItems.toString().padLeft(2, '0'),
                style: appTextStyle(
                    15, FontWeight.w700, AppColors.primaryTextColor),
              ),
              SizedBox(width: width * 0.04),
              SizedBox(
                height: 20,
                child: VerticalDivider(
                  color: AppColors.hintTextColor,
                  thickness: 1.2,
                ),
              ),
              SizedBox(width: width * 0.04),
              AppText(
                text: "Qty",
                style: appTextStyle(
                    15, FontWeight.w600, AppColors.primaryTextColor),
              ),
              SizedBox(width: width * 0.01),
              AppText(
                text: controller.totalCartQuantity % 1 == 0
                    ? controller.totalCartQuantity
                        .toInt()
                        .toString()
                        .padLeft(2, '0')
                    : controller.totalCartQuantity.toStringAsFixed(2),
                style: appTextStyle(
                    15, FontWeight.w700, AppColors.primaryTextColor),
              ),
              const Spacer(),
              AppText(
                text: "₹ ${total.toStringAsFixed(0)}/-",
                style: appTextStyle(
                    18, FontWeight.w800, AppColors.primaryTextColor),
              ),
            ],
          ),

          SizedBox(height: height * 0.005),
          Divider(
            color: AppColors.hintTextColor.withOpacity(0.6),
            thickness: 1,
          ),
          SizedBox(height: height * 0.005),

          // Create / Update / Convert Button
          GestureDetector(
            onTap: canCreate
                ? () async {
                    FocusScope.of(context).unfocus();
                    if (widget.isConvertToSale) {
                      await _submitConvertToSale(context, controller);
                    } else if (widget.isEditQuotation) {
                      await _submitUpdateQuotation(context, controller);
                    } else {
                      await _submitQuotation(context, controller);
                    }
                  }
                : null,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: height * 0.015),
              decoration: BoxDecoration(
                color:
                    canCreate
                        ? AppColors.primaryBlueColor
                        : Colors.grey[400],
                borderRadius: BorderRadius.circular(14),
                boxShadow: canCreate
                    ? [
                        BoxShadow(
                          color: AppColors.primaryBlueColor.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: AppText(
                  text: widget.isConvertToSale
                      ? 'Convert to Sale'
                      : widget.isEditQuotation
                          ? 'Update Quotation'
                          : (controller.selectedCustomer == null
                              ? 'Select Customer to Create'
                              : 'Create Quotation'),
                  style:
                      appTextStyle(15, FontWeight.w700, AppColors.whiteColor),
                ),
              ),
            ),
          ),
          SizedBox(height: height * 0.01),
        ],
      ),
    );
  }

  // ===== SUBMIT QUOTATION =====
  Future<void> _submitQuotation(
      BuildContext context, QuatationController controller) async {
    final cartItems = controller.quotationCart.values.toList();

    final items = cartItems.map((item) {
      return quotation_model.Items(
        itemId: item.itemId,
        variantId: (item.variantId != null && item.variantId != 0)
            ? item.variantId
            : null,
        quantity: item.quantity,
        rate: item.rate,
        tax: item.tax,
        amount: item.totalAmount,
      );
    }).toList();

    final requestData = quotation_model.QuatationRequestModel(
      customerId: controller.selectedCustomerId ?? 0,
      branchId: controller.selectedBranchId ?? 0,
      quotationDate: controller.quotationDate.toIso8601String(),
      subTotal: controller.getCartSubtotal(),
      taxAmount: controller.getCartTotalTax(),
      grandTotal: controller.totalQuotationAmount,
      remarks: controller.remarks,
      items: items,
    );

    final success = await controller.createQuotation(
      context: context,
      quotationData: requestData,
    );

    if (success) {
      await controller.getAllQuotations(context: context);
      controller.clearQuotation();
      if (mounted) {
        // Pop both screens (generate + add quotation)
        Navigator.pop(context);
        Navigator.pop(context);
      }
    }
  }

  // ===== UPDATE QUOTATION =====
  Future<void> _submitUpdateQuotation(
      BuildContext context, QuatationController controller) async {
    final cartItems = controller.quotationCart.values.toList();

    final items = cartItems.map((item) {
      return quotation_model.Items(
        itemId: item.itemId,
        variantId: (item.variantId != null && item.variantId != 0)
            ? item.variantId
            : null,
        multiplier: item.multiplier,
        quantity: item.quantity,
        rate: item.rate,
        tax: item.tax,
        amount: item.totalAmount,
      );
    }).toList();

    final requestData = quotation_model.QuatationRequestModel(
      quotationId: controller.convertQuotationId,
      customerId: controller.selectedCustomerId ?? 0,
      quotationDate: controller.quotationDate.toIso8601String(),
      subTotal: controller.getCartSubtotal(),
      taxAmount: controller.getCartTotalTax(),
      grandTotal: controller.totalQuotationAmount,
      remarks: controller.remarks,
      items: items,
    );

    try {
      LoaderOverlay.show(context);

      if (OfflineManager.isOffline || !ConnectivityService().isConnected) {
        // Update locally in Drift DB
        final db = AppDatabase.instance;
        final headerDao = QuotationHeaderDao(db);
        final itemDaoQ = QuotationItemDao(db);
        final qId = controller.convertQuotationId!;

        await headerDao.updateHeader(QuotationHeadersCompanion(
          quotationId: Value(qId),
          customerId: Value(controller.selectedCustomerId ?? 0),
          subTotal: Value(controller.getCartSubtotal()),
          taxAmount: Value(controller.getCartTotalTax()),
          grandTotal: Value(controller.totalQuotationAmount),
          remarks: Value(controller.remarks),
          updatedAt: Value(DateTime.now()),
        ));

        await itemDaoQ.deleteByHeader(qId);
        for (final item in items) {
          await itemDaoQ.insertItem(QuotationItemsCompanion(
            quotationId: Value(qId),
            itemId: Value(item.itemId ?? 0),
            variantId: Value(item.variantId),
            multiplier: Value(item.multiplier ?? 1.0),
            quantity: Value(item.quantity ?? 0),
            rate: Value(item.rate ?? 0),
            tax: Value(item.tax ?? 0),
            amount: Value(item.amount ?? 0),
          ));
        }

        LoaderOverlay.hide();
        NotifySnackBar.show('Quotation updated locally', SnackBarType.Success);
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.put(
          ApiEndpoint.updateQuatation,
          body: requestData.toJson(),
          requiresAuth: true,
        );

        LoaderOverlay.hide();
        log("Quotation updated response ---> $response");

        NotifySnackBar.show(
          "Quotation updated successfully",
          SnackBarType.Success,
        );
      }

      await controller.getAllQuotations(context: context);
      controller.clearQuotation();
      if (mounted) {
        Navigator.pop(context); // Pop GenerateQuotationScreen
      }
    } catch (e) {
      LoaderOverlay.hide();
      log("Quotation update error ---> $e");
      NotifySnackBar.show(
        "Failed to update quotation: $e",
        SnackBarType.Fail,
      );
    }
  }

  // ===== CONVERT TO SALE =====
  Future<void> _submitConvertToSale(
      BuildContext context, QuatationController controller) async {
    final cartItems = controller.quotationCart.values.toList();

    // Serial number validation
    final serialValidationError = controller.validateSerialNumbersForSale();
    if (serialValidationError != null) {
      NotifySnackBar.show(serialValidationError, SnackBarType.Fail);
      return;
    }

    // Stock validation (only when negative stock entry is disabled)
    final generalSettingsController =
        Provider.of<GeneralSettingsController>(context, listen: false);
    final branchId = controller.selectedBranchId;
    final settings = generalSettingsController.getGeneralSettings.isNotEmpty
        ? generalSettingsController.getGeneralSettings.firstWhere(
            (s) => s.branchId == branchId,
            orElse: () => generalSettingsController.getGeneralSettings.first,
          )
        : null;
    final negativeStockEntry = settings?.negativeStockEntry ?? false;

    if (!negativeStockEntry) {
      final db = AppDatabase.instance;
      final itemDao = ItemDao(db);
      final variantDao = ItemVariantDao(db);
      final insufficientItems = <Map<String, dynamic>>[];

      for (final cartItem in cartItems) {
        double available = 0.0;
        try {
          if (cartItem.variantId != null && cartItem.variantId != 0) {
            final variants = await variantDao.getByItem(cartItem.itemId);
            final match = variants.where((v) => v.id == cartItem.variantId);
            if (match.isNotEmpty) {
              available = match.first.stock;
            }
          } else {
            final item = await itemDao.getById(cartItem.itemId);
            available = item.stock;
          }
        } catch (_) {
          continue;
        }

        if (cartItem.quantity > available) {
          insufficientItems.add({
            'name': cartItem.itemName,
            'available': available,
            'required': cartItem.quantity,
          });
        }
      }

      if (insufficientItems.isNotEmpty) {
        _showInsufficientStockDialog(insufficientItems);
        return;
      }
    }

    final items = cartItems.map((item) {
      return ItemDetail(
        itemId: item.itemId,
        variantId: (item.variantId != null && item.variantId != 0)
            ? item.variantId
            : null,
        quantity: item.quantity,
        rate: item.gstInSalesRate > 0 ? item.gstInSalesRate : item.rate,
        tax: item.tax,
        amount: item.totalAmount,
        gstType: 'Inclusive',
        multiplier: item.multiplier,
        serialNumbers: item.serialNumberAvailable && item.selectedSerialNumbers.isNotEmpty
            ? List<String>.from(item.selectedSerialNumbers)
            : null,
      );
    }).toList();

    final requestModel = AddPosSalesRequestModel(
      customerId: controller.selectedCustomerId ?? 0,
      branchId: controller.selectedBranchId ?? 0,
      taxType: 'GST',
      items: items,
      paymentMethod: 'Cash',
      subtotal: controller.getCartSubtotal(),
      tax: controller.getCartTotalTax(),
      total: controller.totalQuotationAmount,
      cashGiven: controller.totalQuotationAmount,
      billDate: DateTime.now().toIso8601String(),
      quotationId: controller.convertQuotationId,
    );

    // ── OFFLINE: create sale locally ──
    if (OfflineManager.isOffline || !ConnectivityService().isConnected) {
      try {
        LoaderOverlay.show(context);
        await _convertToSaleOffline(requestModel, controller);
        LoaderOverlay.hide();

        NotifySnackBar.show(
          "Quotation converted to sale (offline)",
          SnackBarType.Success,
        );
        await controller.getAllQuotations(context: context);
        controller.clearQuotation();
        if (mounted) {
          Navigator.pop(context); // Pop GenerateQuotationScreen
          Navigator.pop(context); // Pop QuotationDetailScreen
        }
      } catch (e) {
        LoaderOverlay.hide();
        log("Offline convert-to-sale error: $e");
        NotifySnackBar.show("Error: ${e.toString()}", SnackBarType.Fail);
      }
      return;
    }

    try {
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.post(
        ApiEndpoint.createPosSale,
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show("Invalid response format", SnackBarType.Fail);
          return;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? "Failed to convert to sale",
            SnackBarType.Fail,
          );
        } else {
          NotifySnackBar.show(
            message ?? "Quotation converted to sale successfully",
            SnackBarType.Success,
          );
          await controller.getAllQuotations(context: context);
          controller.clearQuotation();
          if (mounted) {
            Navigator.pop(context); // Pop GenerateQuotationScreen
            Navigator.pop(context); // Pop QuotationDetailScreen
          }
        }
      } else {
        NotifySnackBar.show("Failed to convert to sale", SnackBarType.Fail);
      }
    } catch (e) {
      LoaderOverlay.hide();
      NotifySnackBar.show(
        "Error: ${e.toString()}",
        SnackBarType.Fail,
      );
    }
  }

  void _showInsufficientStockDialog(List<Map<String, dynamic>> items) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
            const SizedBox(width: 8),
            Text('Insufficient Stock',
                style: appTextStyle(16, FontWeight.w700, AppColors.primaryTextColor)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: items.map((item) {
              final available = (item['available'] as double);
              final required_ = (item['required'] as double);
              final availStr = available % 1 == 0 ? '${available.toInt()}' : available.toStringAsFixed(1);
              final reqStr = required_ % 1 == 0 ? '${required_.toInt()}' : required_.toStringAsFixed(1);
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
                            style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Available: $availStr, Required: $reqStr',
                            style: appTextStyle(12, FontWeight.w500, Colors.red),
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
            onPressed: () => Navigator.pop(ctx),
            child: Text('OK',
                style: appTextStyle(14, FontWeight.w600, AppColors.primaryBlueColor)),
          ),
        ],
      ),
    );
  }

  /// Creates a POS sale locally from a quotation while offline.
  Future<void> _convertToSaleOffline(
      AddPosSalesRequestModel requestModel,
      QuatationController controller) async {
    final db = AppDatabase.instance;
    final dao = StoreDataDao(db);
    final now = DateTime.now();
    final branchId = requestModel.branchId ?? 0;
    final customerId = requestModel.customerId ?? 0;
    final total = requestModel.total ?? 0.0;
    final subtotal = requestModel.subtotal ?? 0.0;
    final tax = requestModel.tax ?? 0.0;

    // Queue payload in PendingSales for server sync
    final payload = jsonEncode(requestModel.toJson());
    await db.into(db.pendingSales).insert(PendingSalesCompanion(
      jsonPayload: Value(payload),
      createdAt: Value(now),
    ));

    // Generate invoice number from branch prefix
    final storeIdStr = await SecureStorage.getStoreId();
    final storeId = int.tryParse(storeIdStr ?? '') ?? 0;
    String invoiceNumber = 'OFF-${now.millisecondsSinceEpoch}';

    if (branchId > 0) {
      final branch = await dao.getBranch(branchId);
      if (branch != null) {
        final prefix = (branch.invoicePrefix != null && branch.invoicePrefix!.isNotEmpty) ? branch.invoicePrefix! : 'INV';
        final nextNum = branch.invoiceLastNumber + 1;
        invoiceNumber = '$prefix$nextNum';
        await (db.update(db.branches)..where((t) => t.id.equals(branchId)))
            .write(BranchesCompanion(invoiceLastNumber: Value(nextNum)));
      }
    }

    // Insert SalesHeader
    final salesHeaderId = await db.into(db.salesHeaders).insert(
      SalesHeadersCompanion(
        storeId: Value(storeId),
        branchId: Value(branchId),
        customerId: Value(customerId),
        paymentMethod: const Value('Cash'),
        subtotal: Value(subtotal),
        tax: Value(tax),
        total: Value(total),
        taxType: const Value('GST'),
        cashGiven: Value(total),
        invoiceNumber: Value(invoiceNumber),
        invoiceDate: Value(now),
        billNo: Value(invoiceNumber),
        billDates: Value(now),
        status: const Value(InvoiceStatus.active),
        paymentStatus: const Value(PaymentStatus.paid),
        paidAmount: Value(total),
        balanceAmount: const Value(0.0),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );

    // Insert SalesItems + deduct stock
    for (final item in (requestModel.items ?? [])) {
      await db.into(db.salesItems).insert(SalesItemsCompanion(
        salesHeaderId: Value(salesHeaderId),
        itemId: Value(item.itemId ?? 0),
        quantity: Value((item.quantity ?? 0).toDouble()),
        rate: Value(item.rate ?? 0.0),
        taxPercent: Value((item.tax ?? 0).toDouble()),
        tax: Value(((item.tax ?? 0) * (item.quantity ?? 0) * (item.rate ?? 0) / 100).toDouble()),
        amount: Value(item.amount ?? 0.0),
        gstType: Value(item.gstType ?? 'Inclusive'),
        variantId: Value(item.variantId),
        multiplier: Value(item.multiplier ?? 1.0),
      ));

      // Deduct stock
      final itemId = item.itemId;
      if (itemId != null && itemId > 0) {
        final row = await (db.select(db.items)
            ..where((t) => t.id.equals(itemId)))
            .getSingleOrNull();
        if (row != null) {
          final newStock = row.stock - (item.quantity ?? 0);
          await (db.update(db.items)..where((t) => t.id.equals(itemId)))
              .write(ItemsCompanion(stock: Value(newStock.toDouble())));
        }
      }
    }

    // Create journal entries (Debit Cash, Credit Sales)
    final salesLedger = await (db.select(db.ledgers)
      ..where((l) => l.title.equals('Sales'))
      ..where((l) => l.branchId.equals(branchId))
      ..limit(1))
        .getSingleOrNull();

    if (salesLedger != null) {
      final journalId = await db.into(db.journalEntries).insert(
        JournalEntriesCompanion(
          storeId: Value(storeId),
          branchId: Value(branchId),
          voucherNo: Value(invoiceNumber),
          voucherDate: Value(now),
          description: Value('POS Sale (from Quotation) - $invoiceNumber'),
          referenceType: const Value('Sale'),
          referenceId: Value(salesHeaderId),
          createdDate: Value(now),
        ),
      );

      // Credit: Sales ledger
      await db.into(db.journalEntryDetails).insert(
        JournalEntryDetailsCompanion(
          journalEntryId: Value(journalId),
          ledgerId: Value(salesLedger.id),
          debitAmount: const Value(0),
          creditAmount: Value(total),
          narration: Value('Sale $invoiceNumber'),
        ),
      );

      // Debit: Cash ledger
      final cashLedger = await (db.select(db.ledgers)
        ..where((l) => l.title.equals('Cash'))
        ..where((l) => l.branchId.equals(branchId))
        ..limit(1))
          .getSingleOrNull();
      if (cashLedger != null) {
        await db.into(db.journalEntryDetails).insert(
          JournalEntryDetailsCompanion(
            journalEntryId: Value(journalId),
            ledgerId: Value(cashLedger.id),
            debitAmount: Value(total),
            creditAmount: const Value(0),
            narration: Value('Sale $invoiceNumber'),
          ),
        );
      }
    }

    // Mark quotation as converted locally
    final quotationId = controller.convertQuotationId;
    if (quotationId != null && quotationId > 0) {
      await (db.update(db.quotationHeaders)
          ..where((q) => q.quotationId.equals(quotationId)))
          .write(QuotationHeadersCompanion(
        isConvertedToSale: const Value(true),
        convertedSaleId: Value(salesHeaderId),
        convertedAt: Value(now),
      ));
    }
  }
}
