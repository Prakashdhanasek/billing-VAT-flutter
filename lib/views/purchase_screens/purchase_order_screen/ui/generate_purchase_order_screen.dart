import 'dart:io';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_vender_request_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/vender_screen/controller/vender_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/widget/purchase_order_success_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class GeneratePurchaseOrderScreen extends StatefulWidget {
  final int? branchId;

  const GeneratePurchaseOrderScreen({super.key, this.branchId});

  @override
  State<GeneratePurchaseOrderScreen> createState() =>
      _GeneratePurchaseOrderScreenState();
}

class _GeneratePurchaseOrderScreenState
    extends State<GeneratePurchaseOrderScreen> {
  final TextEditingController _remarksController = TextEditingController();
  String? _selectedVendor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final controller = context.read<PurchaseOrderController>();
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppText(
                          text: "Vendor Name",
                          style: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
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
                      style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                      decoration: InputDecoration(
                        hintText: 'Enter vendor name',
                        hintStyle: appTextStyle(14, FontWeight.w400, AppColors.hintTextColor),
                        prefixIcon: Icon(Icons.store_outlined, size: 20, color: AppColors.mediumGrey),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
                          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.red.shade300),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: "Contact Person",
                      style: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
                    ),
                    SizedBox(height: 6),
                    TextFormField(
                      controller: contactPersonController,
                      textCapitalization: TextCapitalization.words,
                      style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                      decoration: InputDecoration(
                        hintText: 'Enter contact person',
                        hintStyle: appTextStyle(14, FontWeight.w400, AppColors.hintTextColor),
                        prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.mediumGrey),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
                          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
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
                    contactPerson: contactPersonController.text.trim().isNotEmpty
                        ? contactPersonController.text.trim()
                        : null,
                  );

                  final venderController = context.read<VenderController>();
                  await venderController.addVendor(
                    context: context,
                    vendorData: vendorData,
                  );

                  final poController = context.read<PurchaseOrderController>();
                  await poController.fetchAllVendor(context: context);

                  if (mounted) {
                    final newVendor = poController.getAllVendor
                        .where((v) => v.vendorName == vendorNameController.text.trim())
                        .firstOrNull;
                    setState(() {
                      _selectedVendor = newVendor?.vendorName;
                    });
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
    final bool isTablet = width >= 600;
    final bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Consumer<PurchaseOrderController>(
      builder: (context, controller, child) {
        final grossAmount = controller.totalGrossAmount;
        final taxAmount = controller.totalTax;
        final total = controller.totalAmount;
        final discount = controller.totalDiscount;

        return Scaffold(
          appBar: CustomAppBar(
            title: "Order Summary",
            centerTitle: false,
            actions: [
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
                        Icon(Icons.person_outline_rounded,
                            size: 16, color: Colors.grey.shade600),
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
                            Icon(Icons.person_rounded,
                                size: 16, color: AppColors.primaryBlueColor),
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
                        .where((v) => v.vendorName != null && v.vendorName!.isNotEmpty)
                        .map((vendor) {
                      return DropdownMenuItem<String>(
                        value: vendor.vendorName,
                        child: Text(
                          vendor.vendorName ?? '',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      );
                    }).toList(),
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
          bottomNavigationBar: _buildBottomBar(grossAmount, taxAmount, total, discount),
          body: controller.cart.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey.shade300),
                      SizedBox(height: 16),
                      AppText(
                        text: "No items in cart",
                        style: appTextStyle(16, FontWeight.w500, AppColors.hintTextColor),
                      ),
                    ],
                  ),
                )
              : (isTablet && isLandscape)
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(24, 16, 12, 16),
                            child: _buildCartItemsSection(
                                controller, width, height),
                          ),
                        ),
                        Container(
                            width: 1, color: Colors.grey.shade200),
                        Expanded(
                          flex: 4,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(12, 16, 24, 16),
                            child: _buildRemarksSection(width, height),
                          ),
                        ),
                      ],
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
                            _buildCartItemsSection(controller, width, height),
                            SizedBox(height: height * 0.02),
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
    PurchaseOrderController controller,
    double width,
    double height,
  ) {
    return Container(
      padding: EdgeInsets.all(width * 0.04),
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
                style: appTextStyle(16, FontWeight.w700, AppColors.primaryTextColor),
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
              final cartKey = entry.key;
              final cartItem = entry.value;
              final item = cartItem.item;

              return _buildCartItemTile(controller, cartItem, item, cartKey, width, height);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemTile(
    PurchaseOrderController controller,
    PurchaseOrderCartItem cartItem,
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
          Row(
            children: [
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
                  style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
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
                  child: Icon(Icons.delete_outline, size: 16, color: Colors.red),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Cost', '₹${cartItem.cost.toStringAsFixed(2)}', Colors.black),
                    SizedBox(height: 4),
                    _buildInfoRow('Cost Inc', '₹${cartItem.costInc.toStringAsFixed(2)}', Colors.black),
                    SizedBox(height: 4),
                    _buildInfoRow('Gross', '₹${cartItem.grossAmount.toStringAsFixed(2)}', Colors.black),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildInfoRow('GST', '${cartItem.taxRate.toStringAsFixed(1)}%', Colors.black, alignEnd: true),
                    SizedBox(height: 4),
                    _buildInfoRow('Tax Amount', '₹${cartItem.taxAmount.toStringAsFixed(2)}', Colors.black, alignEnd: true),
                    SizedBox(height: 4),
                    _buildInfoRow('Discount', '₹${cartItem.discountAmount.toStringAsFixed(2)}', Colors.red, alignEnd: true),
                    SizedBox(height: 4),
                    _buildInfoRow('Total', '₹${cartItem.totalPrice.toStringAsFixed(2)}', Colors.green.shade700, alignEnd: true),
                  ],
                ),
              ),
            ],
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
  }) {
    return Expanded(
      flex: flex,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.hintTextColor),
          ),
          SizedBox(height: 4),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primaryBlueColor.withOpacity(0.5)),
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
      mainAxisAlignment: alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        Text(
          '$label : ',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryTextColor),
        ),
        Text(
          value,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: valueColor),
        ),
      ],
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
                child: Icon(Icons.edit_note_rounded, size: 16, color: Colors.orange.shade600),
              ),
              SizedBox(width: 8),
              Text(
                'Remarks',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primaryTextColor),
              ),
              SizedBox(width: 6),
              Text(
                '(Optional)',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.hintTextColor),
              ),
            ],
          ),
          SizedBox(height: 10),
          TextField(
            controller: _remarksController,
            maxLines: 1,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: 'Add notes for this purchase order...',
              hintStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.hintTextColor),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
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
    final bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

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
        vertical: isTablet ? (isLandscape ? 10 : 14) : height * 0.02,
        horizontal: isTablet ? (isLandscape ? 32 : 24) : width * 0.05,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryRow('Total Value', grossAmount - discount),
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
                    style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  AppText(
                    text: '₹${total.toStringAsFixed(2)}',
                    style: appTextStyle(isTablet ? 26 : 22, FontWeight.w800, AppColors.primaryTextColor),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: height * 0.015),
          Consumer<PurchaseOrderController>(
            builder: (context, controller, _) {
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
                    ? () => _submitPurchaseOrder(controller, selectedVendorId!)
                    : null,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                      vertical: isTablet ? 16 : height * 0.018),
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
                        Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        AppText(
                          text: "Submit Purchase Order",
                          style: appTextStyle(15, FontWeight.w700, AppColors.whiteColor),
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

  static bool _isLocalFile(String path) {
    return path.startsWith('/data/') ||
        path.startsWith('/storage/') ||
        path.contains('/cache/') ||
        path.contains('/app_flutter/') ||
        (!path.startsWith('http://') &&
            !path.startsWith('https://') &&
            !path.startsWith('/'));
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

  void _submitPurchaseOrder(
    PurchaseOrderController controller,
    int vendorId,
  ) async {
    if (widget.branchId == null) {
      NotifySnackBar.show('Branch not selected', SnackBarType.Fail);
      return;
    }

    final purchaseOrderItems = controller.cart.entries.map((entry) {
      final cartItem = entry.value;
      final variantType = cartItem.item.variantType ?? 0;

      final Map<String, dynamic> orderItem = {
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

      if (variantType == 2 && cartItem.variantId != null) {
        orderItem['variantId'] = cartItem.variantId;
      }
      if (cartItem.multiplier != null) {
        orderItem['multiplier'] = cartItem.multiplier;
      }
      if (cartItem.variantName != null) {
        orderItem['variantName'] = cartItem.variantName;
      }

      return orderItem;
    }).toList();

    final orderId = await controller.addPurchaseOrder(
      context: context,
      branchId: widget.branchId!,
      vendorId: vendorId,
      orderDate: DateTime.now(),
      subTotal: controller.totalTaxableAmount,
      taxAmount: controller.totalTax,
      discountAmount: controller.totalDiscount,
      grandTotal: controller.totalAmount,
      remarks: _remarksController.text,
      purchaseOrderItems: purchaseOrderItems,
    );

    if (controller.errorMessage == null && orderId != null) {
      controller.clearCart();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => PurchaseOrderSuccessScreen(
            purchaseOrderId: orderId,
          ),
        ),
        (route) => route.isFirst,
      );
    } else {
      NotifySnackBar.show('Failed to create purchase order', SnackBarType.Fail);
    }
  }
}

/// A TextField that auto-selects all text on tap for quick editing
class _SelectAllTextField extends StatefulWidget {
  final String value;
  final bool isPercent;
  final bool isInteger;
  final Function(double) onChanged;

  const _SelectAllTextField({
    required this.value,
    required this.isPercent,
    required this.isInteger,
    required this.onChanged,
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
        if (_controller.text != widget.value) {
          _controller.text = widget.value;
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant _SelectAllTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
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
        color: AppColors.primaryTextColor,
      ),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10),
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
        final parsed = double.tryParse(text);
        if (parsed != null) {
          if (widget.isPercent && parsed > 100) return;
          if (widget.isInteger && parsed < 1) return;
          widget.onChanged(parsed);
        }
      },
    );
  }
}
