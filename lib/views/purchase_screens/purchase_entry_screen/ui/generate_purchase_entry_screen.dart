import 'dart:io';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_vender_request_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/vender_screen/controller/vender_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/controller/purchase_entry_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/widget/PurchaseSuccessScreen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class GeneratePurchaseEntryScreen extends StatefulWidget {
  final int? branchId;

  const GeneratePurchaseEntryScreen({super.key, this.branchId});

  @override
  State<GeneratePurchaseEntryScreen> createState() =>
      _GeneratePurchaseEntryScreenState();
}

class _GeneratePurchaseEntryScreenState
    extends State<GeneratePurchaseEntryScreen> {
  String _paymentType = 'Cash';
  String _taxType = 'GST';
  final TextEditingController _remarksController = TextEditingController();
  String? _selectedVendor;

  // Serial number expansion state: cartKey -> expanded
  final Map<int, bool> _serialExpanded = {};
  // Serial number text controllers: cartKey -> list of controllers (one per qty)
  final Map<int, List<TextEditingController>> _serialControllers = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Fetch vendors and auto-select "Default"
      final controller = context.read<PurchaseEntryController>();
      await controller.fetchAllVendor(context: context);
      final vendors = controller.getAllVendor;
      final defaultVendor = vendors
              .where((v) => v.vendorName == 'Default')
              .firstOrNull ??
          (vendors.isNotEmpty ? vendors.first : null);
      if (defaultVendor != null && defaultVendor.vendorName != null) {
        setState(() {
          _selectedVendor = defaultVendor.vendorName;
        });
      }
    });
  }

  @override
  void dispose() {
    _remarksController.dispose();
    for (final controllers in _serialControllers.values) {
      for (final c in controllers) {
        c.dispose();
      }
    }
    _serialControllers.clear();
    super.dispose();
  }

  void _showQuickAddVendorDialog() {
    final vendorNameController = TextEditingController();
    final contactPersonController = TextEditingController();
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
                text: "Quick Add Vendor",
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
                // Vendor Name Field
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppText(
                          text: "Vendor Name",
                          style: appTextStyle(
                            12,
                            FontWeight.w500,
                            AppColors.hintTextColor,
                          ),
                        ),
                        Text(
                          ' *',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    TextFormField(
                      controller: vendorNameController,
                      textCapitalization: TextCapitalization.words,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter vendor name',
                        hintStyle: appTextStyle(
                          14,
                          FontWeight.w400,
                          AppColors.hintTextColor,
                        ),
                        prefixIcon: Icon(
                          Icons.store_outlined,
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
                          return 'Please enter vendor name';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
                SizedBox(height: 16),
                // Contact Person Field
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: "Contact Person",
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                    ),
                    SizedBox(height: 6),
                    TextFormField(
                      controller: contactPersonController,
                      textCapitalization: TextCapitalization.words,
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter contact person',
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
                      ),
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

                  final vendorData = AddVenderRequestModel(
                    vendorName: vendorNameController.text.trim(),
                    contactPerson:
                        contactPersonController.text.trim().isNotEmpty
                            ? contactPersonController.text.trim()
                            : null,
                  );

                  final venderController = context.read<VenderController>();
                  await venderController.addVendor(
                    context: context,
                    vendorData: vendorData,
                  );

                  // Refresh vendor list in purchase entry controller
                  final purchaseController =
                      context.read<PurchaseEntryController>();
                  await purchaseController.fetchAllVendor(context: context);

                  // Auto-select the newly added vendor
                  if (mounted) {
                    final newVendor = purchaseController.getAllVendor
                        .where((v) =>
                            v.vendorName ==
                            vendorNameController.text.trim())
                        .firstOrNull;
                    setState(() {
                      _selectedVendor = newVendor?.vendorName;
                    });
                  }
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
                text: "Add Vendor",
                style: appTextStyle(14, FontWeight.w700, AppColors.whiteColor),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    final isTablet = width >= 600;

    return Consumer<PurchaseEntryController>(
      builder: (context, controller, child) {
        // Calculate totals
        final grossAmount = controller.totalGrossAmount;
        final taxAmount = controller.totalTax;
        final total = controller.totalAmount;
        final discount = controller.totalDiscount;

        return Scaffold(
          appBar: CustomAppBar(
            title: "Summary",
            centerTitle: false,
            actions: [
              //add vendor icon button
              GestureDetector(
                onTap: _showQuickAddVendorDialog,
                child: Container(
                  margin: EdgeInsets.only(right: 8),
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primaryBlueColor.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Icons.person_add_rounded,
                    color: AppColors.primaryBlueColor,
                    size: 18,
                  ),
                ),
              ),

              // Vendor Selector
              Container(
                margin: EdgeInsets.only(right: 12),
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _selectedVendor != null
                      ? AppColors.primaryBlueColor.withOpacity(0.1)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                  border: _selectedVendor != null
                      ? Border.all(
                          color: AppColors.primaryBlueColor.withOpacity(0.3),
                          width: 1,
                        )
                      : null,
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedVendor,
                    isDense: true,
                    hint: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        SizedBox(width: 4),
                        Text(
                          "Vendor",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _selectedVendor != null
                          ? AppColors.primaryBlueColor
                          : Colors.grey.shade600,
                      size: 18,
                    ),
                    selectedItemBuilder: (context) {
                      return controller.getAllVendor.map((vendor) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.person_rounded,
                              size: 16,
                              color: AppColors.primaryBlueColor,
                            ),
                            SizedBox(width: 4),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: 80),
                              child: Text(
                                vendor.vendorName ?? '',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryBlueColor,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        );
                      }).toList();
                    },
                    items: controller.getAllVendor
                        .where(
                          (v) =>
                              v.vendorName != null && v.vendorName!.isNotEmpty,
                        )
                        .map((vendor) {
                          return DropdownMenuItem<String>(
                            value: vendor.vendorName,
                            child: Text(
                              vendor.vendorName ?? '',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        })
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedVendor = value;
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomBar(
            grossAmount,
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
              : (isTablet && MediaQuery.of(context).orientation == Orientation.landscape)
                  // ── Tablet Landscape: 2-panel side-by-side ──
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left panel: Cart items (scrollable)
                        Expanded(
                          flex: 5,
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(32, 20, 16, 20),
                            child: _buildCartItemsSection(controller, width, height),
                          ),
                        ),
                        // Vertical divider
                        VerticalDivider(width: 1, color: Colors.grey.shade200),
                        // Right panel: Payment / Tax / Remarks (scrollable)
                        Expanded(
                          flex: 4,
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(16, 20, 32, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildPaymentTypeSection(width, height),
                                SizedBox(height: 16),
                                _buildTaxTypeSection(width, height),
                                SizedBox(height: 16),
                                _buildRemarksSection(width, height),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  // ── Mobile / Tablet Portrait: stacked ──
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
                        _buildCartItemsSection(controller, width, height),

                        SizedBox(height: height * 0.02),

                        // Payment Type Selection
                        _buildPaymentTypeSection(width, height),

                        SizedBox(height: height * 0.02),

                        // Tax Type Selection
                        _buildTaxTypeSection(width, height),

                        SizedBox(height: height * 0.02),

                        // Remarks Section
                        _buildRemarksSection(width, height),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildCartItemsSection(
    PurchaseEntryController controller,
    double width,
    double height,
  ) {
    final bool isTablet = width >= 600;
    return Container(
      padding: EdgeInsets.all(isTablet ? 20 : width * 0.04),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: "Items (${controller.totalItems})",
                style: appTextStyle(
                  16,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
              AppText(
                text: "Qty: ${controller.totalQuantity}",
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ],
          ),
          SizedBox(height: height * 0.015),
          ListView.separated(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: controller.cart.length,
            separatorBuilder: (_, __) => Divider(color: Colors.grey.shade200),
            itemBuilder: (context, index) {
              final entry = controller.cart.entries.elementAt(index);
              final cartKey = entry.key; // Use cart key for variants
              final cartItem = entry.value;
              final item = cartItem.item;

              return _buildCartItemTile(
                controller,
                cartItem,
                item,
                cartKey,
                width,
                height,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemTile(
    PurchaseEntryController controller,
    PurchaseCartItem cartItem,
    dynamic item,
    int cartKey,
    double width,
    double height,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: height * 0.012),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item Name & Delete Row
          Row(
            children: [
              // Item Image
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _isLocalFile(_getImageUrl(item.imageUrl))
                            ? Image.file(
                                File(_getImageUrl(item.imageUrl)),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.inventory_2_outlined,
                                  size: 18,
                                  color: Colors.grey.shade400,
                                ),
                              )
                            : CachedNetworkImage(
                                imageUrl: _getImageUrl(item.imageUrl),
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Icon(
                                  Icons.inventory_2_outlined,
                                  size: 18,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                      )
                    : Icon(
                        Icons.inventory_2_outlined,
                        size: 18,
                        color: Colors.grey.shade400,
                      ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: AppText(
                  text: controller.getItemDisplayName(item),
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Delete Button
              GestureDetector(
                onTap: () {
                  controller.deleteFromCart(cartKey);
                },
                child: Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.delete_outline,
                    size: 16,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),

          // Qty, Rate, Sale Rate, MRP, Disc % - Editable Fields Row
          Row(
            children: [
              _buildEditableField(
                'Qty',
                cartItem.quantity,
                (value) => controller.setItemQuantity(cartKey, value),
                isInteger: false,
               
              ),
              SizedBox(width: 8),
              _buildEditableField(
                'Purchase Rate',
                cartItem.purchaseRate,
                (value) => controller.updatePurchaseRate(cartKey, value),
                flex: 3,
                isPurchaseRate: true,
              ),
              SizedBox(width: 8),
              _buildEditableField(
                'Sale Rate',
                cartItem.saleRate,
                (value) => controller.updateSaleRate(cartKey, value),
              ),
              SizedBox(width: 8),
              _buildEditableField(
                'MRP',
                cartItem.mrp,
                (value) => controller.updateMrp(cartKey, value),
              ),
              SizedBox(width: 8),
              _buildEditableField(
                'Disc %',
                cartItem.discount,
                (value) => controller.updateDiscount(cartKey, value),
                isPercent: true,
                
              ),
            ],
          ),
          SizedBox(height: 12),

          // Cost/Gross Info & Tax/Total Info Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Side - Cost, Cost Inc, Gross
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow(
                      'Cost',
                      '₹${cartItem.cost.toStringAsFixed(2)}',
                      Colors.black,
                    ),
                    SizedBox(height: 4),
                    _buildInfoRow(
                      'Cost Inc',
                      '₹${cartItem.costInc.toStringAsFixed(2)}',
                      Colors.black,
                    ),
                    SizedBox(height: 4),
                    _buildInfoRow(
                      'Gross',
                      '₹${cartItem.grossAmount.toStringAsFixed(2)}',
                      Colors.black,
                    ),
                  ],
                ),
              ),
              // Right Side - GST, Tax Amount, Discount, Total
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildInfoRow(
                      'GST',
                      '${cartItem.taxRate.toStringAsFixed(1)}%',
                      Colors.black,
                      alignEnd: true,
                    ),
                    SizedBox(height: 4),
                    _buildInfoRow(
                      'Tax Amount',
                      '₹${cartItem.taxAmount.toStringAsFixed(2)}',
                      Colors.black,
                      alignEnd: true,
                    ),
                    SizedBox(height: 4),
                    _buildInfoRow(
                      'Discount',
                      '₹${cartItem.discountAmount.toStringAsFixed(2)}',
                      Colors.red,
                      alignEnd: true,
                    ),
                    SizedBox(height: 4),
                    _buildInfoRow(
                      'Total',
                      '₹${cartItem.totalPrice.toStringAsFixed(2)}',
                      Colors.green.shade700,
                      alignEnd: true,
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Serial Numbers Section (only for serialNumberAvailable items)
          if (item.serialNumberAvailable == true)
            _buildSerialNumbersSection(cartItem, cartKey),
        ],
      ),
    );
  }

  /// Returns or resizes the list of TextEditingControllers for a cart item's serial numbers.
  List<TextEditingController> _getSerialControllers(int cartKey, int qty) {
    if (!_serialControllers.containsKey(cartKey)) {
      _serialControllers[cartKey] = [];
    }
    final list = _serialControllers[cartKey]!;
    while (list.length < qty) {
      list.add(TextEditingController());
    }
    while (list.length > qty) {
      list.last.dispose();
      list.removeLast();
    }
    return list;
  }

  Widget _buildSerialNumbersSection(PurchaseCartItem cartItem, int cartKey) {
    final qty = cartItem.quantity.toInt().clamp(1, 999);
    final expanded = _serialExpanded[cartKey] ?? false;
    final controllers = _getSerialControllers(cartKey, qty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 20, thickness: 1),
        // Header row
        InkWell(
          onTap: () {
            setState(() {
              _serialExpanded[cartKey] = !expanded;
            });
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 16,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Serial Numbers',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryTextColor,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Qty $qty',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primaryBlueColor,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Expanded: serial number text fields
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              children: List.generate(qty, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: controllers[i],
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      hintText: 'Serial #${i + 1}',
                      hintStyle: TextStyle(
                        fontSize: 12,
                        color: AppColors.hintTextColor,
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '${i + 1}.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.mediumGrey,
                          ),
                        ),
                      ),
                      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                      filled: true,
                      fillColor: Colors.grey.shade50,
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
                  ),
                );
              }),
            ),
          ),
          crossFadeState: expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 250),
        ),
      ],
    );
  }

  Widget _buildValueBox(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.hintTextColor,
            ),
          ),
          SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableField(
    String label,
    double value,
    Function(double) onChanged, {
    bool isPercent = false,
    bool isInteger = false,
    int flex = 2,
    bool isPurchaseRate = false,
  }) {
    final bool showError = (isPurchaseRate && value <= 0) || (isPercent && value > 100);
    return Expanded(
      flex: flex,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: showError ? Colors.red : AppColors.hintTextColor,
            ),
          ),
          SizedBox(height: 4),
          Container(
            decoration: BoxDecoration(
              color: showError ? Colors.red.withOpacity(0.05) : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: showError
                    ? Colors.red
                    : AppColors.primaryBlueColor.withOpacity(0.5),
                width: showError ? 1.5 : 1,
              ),
            ),
            child: _SelectAllTextField(
              value: isInteger
                  ? value.toInt().toString()
                  : isPercent
                      ? value.toStringAsFixed(0)
                      : value.toStringAsFixed(1),
              isPercent: isPercent,
              isInteger: isInteger,
              onChanged: onChanged,
              isError: showError,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value,
    Color valueColor, {
    bool alignEnd = false,
  }) {
    return Row(
      mainAxisAlignment: alignEnd
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: [
        Text(
          '$label : ',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryTextColor,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentTypeSection(double width, double height) {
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
          Text(
            'Payment:',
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
                  onTap: () => setState(() => _paymentType = 'Cash'),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: _paymentType == 'Cash'
                          ? AppColors.primaryBlueColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: _paymentType == 'Cash'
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
                      'Cash',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _paymentType == 'Cash'
                            ? Colors.white
                            : Colors.grey.shade600,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _paymentType = 'Credit'),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: _paymentType == 'Credit'
                          ? AppColors.primaryBlueColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: _paymentType == 'Credit'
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
                      'Credit',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _paymentType == 'Credit'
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

  Widget _buildTaxTypeSection(double width, double height) {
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
                  onTap: () => setState(() => _taxType = 'GST'),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: _taxType == 'GST'
                          ? AppColors.primaryBlueColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: _taxType == 'GST'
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
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _taxType == 'GST'
                            ? Colors.white
                            : Colors.grey.shade600,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _taxType = 'IGST'),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: _taxType == 'IGST'
                          ? AppColors.primaryBlueColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: _taxType == 'IGST'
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
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _taxType == 'IGST'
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

  Widget _buildRemarksSection(double width, double height) {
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
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.edit_note_rounded,
                  size: 16,
                  color: Colors.orange.shade600,
                ),
              ),
              SizedBox(width: 8),
              Text(
                'Remarks',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryTextColor,
                ),
              ),
              SizedBox(width: 6),
              Text(
                '(Optional)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: AppColors.hintTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          TextField(
            controller: _remarksController,
            maxLines: 1,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: 'Add notes for this purchase...',
              hintStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.hintTextColor,
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade200),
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
        ],
      ),
    );
  }

  Widget _buildBottomBar(
    double grossAmount,
    double taxAmount,
    double total,
    double discount,
  ) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final bool isTablet = width >= 600;
    final bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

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
        vertical: isTablet ? (isLandscape ? 12 : 16) : height * 0.02,
        horizontal: isTablet ? (isLandscape ? 32 : 32) : width * 0.05,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Summary Row
          

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [   
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                 _buildSummaryRow('Total Value', grossAmount - discount),

                  // Row(
                  //   children: [
                  //     _buildSummaryRow('Gross Total', grossAmount),
                  //     SizedBox(width: 8),
                  //     Text("|"),
                  //      SizedBox(width: 8),
                  //      _buildSummaryRow('Total Value', grossAmount - discount),
                  //   ],
                  // ),
                 
                  if (discount > 0)
                    _buildSummaryRow('Discount', -discount, isDiscount: true),
                  _buildSummaryRow('Tax', taxAmount),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppText(
                    text: 'Grand Total',
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                  AppText(
                    text: '₹${total.toStringAsFixed(2)}',
                    style: appTextStyle(
                      isTablet ? 26 : 22,
                      FontWeight.w800,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),
            ],
          ),

          SizedBox(height: height * 0.015),

          // Submit Button
          Consumer<PurchaseEntryController>(
            builder: (context, controller, _) {
              // Find the selected vendor's ID
              int? selectedVendorId;
              if (_selectedVendor != null) {
                final vendor = controller.getAllVendor
                    .where((v) => v.vendorName == _selectedVendor)
                    .firstOrNull;
                selectedVendorId = vendor?.id;
              }

              final isEnabled =
                  selectedVendorId != null &&
                  controller.cart.isNotEmpty &&
                  widget.branchId != null;

              return GestureDetector(
                onTap: isEnabled
                    ? () => _submitPurchaseEntry(controller, selectedVendorId!)
                    : null,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: isTablet ? 18 : height * 0.018),
                  decoration: BoxDecoration(
                    color: isEnabled
                        ? AppColors.primaryBlueColor
                        : AppColors.primaryBlueColor.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: Colors.white,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        AppText(
                          text: "Submit Purchase Entry",
                          style: appTextStyle(
                            15,
                            FontWeight.w700,
                            AppColors.whiteColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          SizedBox(height: height * 0.01),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    double value, {
    bool isDiscount = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          AppText(
            text: '$label: ',
            style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
          ),
          AppText(
            text: '${isDiscount ? "-" : ""}₹${value.abs().toStringAsFixed(2)}',
            style: appTextStyle(
              12,
              FontWeight.w600,
              isDiscount ? AppColors.redColor : AppColors.primaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  void _showQuantityDialog(int? itemId, double currentQuantity) {
    if (itemId == null) return;

    final TextEditingController qtyController = TextEditingController(
      text: currentQuantity % 1 == 0
          ? currentQuantity.toInt().toString()
          : currentQuantity.toString(),
    );

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: AppText(
            text: "Enter Quantity",
            style: appTextStyle(
              18,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          content: TextField(
            controller: qtyController,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Quantity',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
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
              onPressed: () {
                final qty = double.tryParse(qtyController.text);
                if (qty != null && qty > 0) {
                  Provider.of<PurchaseEntryController>(
                    context,
                    listen: false,
                  ).setItemQuantity(itemId, qty);
                  Navigator.pop(dialogContext);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
              ),
              child: AppText(
                text: "Update",
                style: appTextStyle(14, FontWeight.w700, AppColors.whiteColor),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showDiscountDialog(int? itemId, double currentDiscount) {
    if (itemId == null) return;

    final TextEditingController discountController = TextEditingController(
      text: currentDiscount == 0 ? '' : currentDiscount.toStringAsFixed(0),
    );
    
    final ValueNotifier<bool> isInvalid = ValueNotifier<bool>(false);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: AppText(
            text: "Enter Discount %",
            style: appTextStyle(
              18,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          content: ValueListenableBuilder<bool>(
            valueListenable: isInvalid,
            builder: (context, invalid, _) {
              return TextField(
                controller: discountController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(3),
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                onChanged: (value) {
                  // Real-time validation
                  final discount = double.tryParse(value);
                  isInvalid.value = discount != null && discount > 100;
                },
                decoration: InputDecoration(
                  labelText: 'Discount Percentage',
                  labelStyle: appTextStyle(
                    13,
                    FontWeight.w500,
                    invalid ? AppColors.primaryTextColor : AppColors.primaryBlueColor,
                  ),
                  suffixText: '%',
                  suffixStyle: appTextStyle(
                    14,
                    FontWeight.w500,
                    invalid ? Colors.red : AppColors.primaryTextColor,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: invalid ? Colors.red : AppColors.borderColor,
                      width: invalid ? 2 : 1,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: invalid ? Colors.red : AppColors.borderColor,
                      width: invalid ? 2 : 1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: invalid ? Colors.red : AppColors.primaryBlueColor,
                      width: 2,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: Colors.red,
                      width: 2,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: Colors.red,
                      width: 2,
                    ),
                  ),
                  errorText: invalid ? 'Discount cannot exceed 100%' : null,
                  errorStyle: appTextStyle(
                    12,
                    FontWeight.w400,
                    Colors.red,
                  ),
                ),
              );
            },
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
              onPressed: () {
                final discount = double.tryParse(discountController.text);
                
                // Clear discount if field is empty
                if (discountController.text.isEmpty) {
                  Provider.of<PurchaseEntryController>(
                    context,
                    listen: false,
                  ).updateDiscount(itemId, 0);
                  Navigator.pop(dialogContext);
                  return;
                }
                
                if (discount != null && discount >= 0 && discount <= 100) {
                  Provider.of<PurchaseEntryController>(
                    context,
                    listen: false,
                  ).updateDiscount(itemId, discount);
                  Navigator.pop(dialogContext);
                } else if (discount != null && discount > 100) {
                  // Validation failed, stay in dialog
                  isInvalid.value = true;
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
              ),
              child: AppText(
                text: "Apply",
                style: appTextStyle(14, FontWeight.w700, AppColors.whiteColor),
              ),
            ),
          ],
        );
      },
    );
  }

  String _getImageUrl(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return '';
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'))
      return imageUrl;
    if (imageUrl.startsWith('/data/') || imageUrl.startsWith('/storage/') ||
        imageUrl.contains('/cache/') || imageUrl.contains('/app_flutter/'))
      return imageUrl;
    if (imageUrl.startsWith('/'))
      return '${ApiEndpoint.baseUrl}$imageUrl';
    return '${ApiEndpoint.baseUrl}/$imageUrl';
  }

  bool _isLocalFile(String path) {
    return path.startsWith('/data/') ||
        path.startsWith('/storage/') ||
        path.contains('/cache/') ||
        path.contains('/app_flutter/') ||
        (!path.startsWith('http://') &&
            !path.startsWith('https://') &&
            !path.startsWith('/'));
  }

  void _submitPurchaseEntry(
    PurchaseEntryController controller,
    int vendorId,
  ) async {
    if (widget.branchId == null) {
      NotifySnackBar.show('Branch not selected', SnackBarType.Fail);
      return;
    }

    // Validate all cart items
    for (var entry in controller.cart.entries) {
      final cartItem = entry.value;
      final itemName = controller.getItemDisplayName(cartItem.item);

      // Validate quantity
      if (cartItem.quantity <= 0) {
        NotifySnackBar.show(
          'Quantity must be greater than 0 for "$itemName"',
          SnackBarType.Fail,
        );
        return;
      }

      // Validate purchase rate
      if (cartItem.purchaseRate <= 0) {
        NotifySnackBar.show(
          'Purchase Rate cannot be zero for "$itemName"',
          SnackBarType.Fail,
        );
        return;
      }

      // Validate discount
      if (cartItem.discount < 0 || cartItem.discount > 100) {
        NotifySnackBar.show(
          'Discount must be between 0 and 100 for "$itemName"',
          SnackBarType.Fail,
        );
        return;
      }
    }

    // Validate serial numbers for serialNumberAvailable items
    for (var entry in controller.cart.entries) {
      final cartItem = entry.value;
      if (cartItem.item.serialNumberAvailable == true) {
        final cartKey = entry.key;
        final qty = cartItem.quantity.toInt();
        final controllers = _serialControllers[cartKey] ?? [];
        final itemName = controller.getItemDisplayName(cartItem.item);
        for (int i = 0; i < qty; i++) {
          final text = i < controllers.length ? controllers[i].text.trim() : '';
          if (text.isEmpty) {
            NotifySnackBar.show(
              'Please enter serial number ${i + 1} for "$itemName"',
              SnackBarType.Fail,
            );
            return;
          }
        }
      }
    }

    // Prepare purchase items
    final purchaseItems = controller.cart.entries.map((entry) {
      final cartKey = entry.key;
      final cartItem = entry.value;
      final variantType = cartItem.item.variantType ?? 0;
      
      // Base purchase item fields (for variantType 0 and 1)
      final Map<String, dynamic> purchaseItem = {
        'itemId': cartItem.item.id,
        'quantity': cartItem.quantity,
        'rate': cartItem.purchaseRate,
        'saleRate': cartItem.saleRate,
        'mrp': cartItem.mrp,
        'discountPercent': cartItem.discount,
        'taxPercent': cartItem.taxRate,
        'saleTaxInclusive': cartItem.item.salesInclusive ?? true,
        'purchaseTaxInclusive': cartItem.isPurchaseInclusive,
      };
      
      // Only include variantId for Feature type variants (variantType == 2)
      if (variantType == 2 && cartItem.variantId != null) {
        purchaseItem['variantId'] = cartItem.variantId;
      }

      // Include serial numbers for serialNumberAvailable items
      if (cartItem.item.serialNumberAvailable == true) {
        final controllers = _serialControllers[cartKey] ?? [];
        final serials = controllers
            .map((c) => c.text.trim())
            .where((s) => s.isNotEmpty)
            .toList();
        if (serials.isNotEmpty) {
          purchaseItem['serialNumbers'] = serials;
        }
      }
      
      return purchaseItem;
    }).toList();

    final purchaseId = await controller.addPurchaseEntry(
      context: context,
      branchId: widget.branchId!,
      vendorId: vendorId,
      invoiceDate: DateTime.now(),
      subTotal: controller.totalTaxableAmount,
      taxAmount: controller.totalTax,
      discountAmount: controller.totalDiscount,
      grandTotal: controller.totalAmount,
      paymentType: _paymentType,
      taxType: _taxType,
      remarks: _remarksController.text,
      purchaseItems: purchaseItems,
    );

    if (controller.errorMessage == null && purchaseId != null) {
      controller.clearCart();

      if (purchaseId == -1) {
        // Purchase was queued for sync (no internet)
        NotifySnackBar.show(
          'Purchase saved locally. Will sync when online.',
          SnackBarType.Success,
        );
        // Go back to first route (no invoice to show)
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        // Navigate to success screen with purchaseId only
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => Purchasesuccessscreen(purchaseId: purchaseId),
          ),
          (route) => route.isFirst,
        );
      }
    } else {
      NotifySnackBar.show('Failed to create purchase entry', SnackBarType.Fail);
    }
  }
}

/// A TextField that auto-selects all text on tap for quick editing
class _SelectAllTextField extends StatefulWidget {
  final String value;
  final bool isPercent;
  final bool isInteger;
  final Function(double) onChanged;
  final bool isError;

  const _SelectAllTextField({
    required this.value,
    required this.isPercent,
    required this.isInteger,
    required this.onChanged,
    this.isError = false,
  });

  @override
  State<_SelectAllTextField> createState() => _SelectAllTextFieldState();
}

class _SelectAllTextFieldState extends State<_SelectAllTextField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      _isFocused = _focusNode.hasFocus;
      if (!_isFocused) {
        // When losing focus, reformat to match the external value
        if (_controller.text != widget.value) {
          _controller.text = widget.value;
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant _SelectAllTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only update text from parent when NOT focused (user not editing)
    if (!_isFocused && oldWidget.value != widget.value && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      focusNode: _focusNode,
      keyboardType: TextInputType.numberWithOptions(
        decimal: !widget.isPercent && !widget.isInteger,
      ),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: widget.isError ? Colors.red : AppColors.primaryTextColor,
      ),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 10,
        ),
        border: InputBorder.none,
      ),
      onTap: () {
        _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _controller.text.length,
        );
      },
      inputFormatters: widget.isPercent || widget.isInteger
          ? [FilteringTextInputFormatter.digitsOnly]
          : [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
      onChanged: (text) {
        // Handle empty text - set to 0 for discount %
        if (text.isEmpty && widget.isPercent) {
          widget.onChanged(0);
          return;
        }
        
        final parsed = double.tryParse(text);
        if (parsed != null) {
          // Always call onChanged with the parsed value, even if invalid
          // The parent widget will handle validation display
          widget.onChanged(parsed);
        }
      },
    );
  }
}
