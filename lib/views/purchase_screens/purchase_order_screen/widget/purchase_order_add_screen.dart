import 'dart:developer';

import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/controller/purchase_entry_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/widget/purchase_order_submit.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/GetAllProduct_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/CustomDropdownWidget.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class PurchaseOrderAddScreen extends StatefulWidget {
  const PurchaseOrderAddScreen({super.key});

  @override
  State<PurchaseOrderAddScreen> createState() => _PurchaseOrderAddScreenState();
}

class PurchaseOrderItem {
  int? productId;
  String? productName;
  int quantity;
  double rate;
  double totalAmount;
  String? gstType; // Inclusive or Exclusive
  double taxPercent; // Tax percentage (e.g., 18)

  PurchaseOrderItem({
    this.productId,
    this.productName,
    this.quantity = 1,
    this.rate = 0.0,
    this.totalAmount = 0.0,
    this.gstType,
    this.taxPercent = 0.0,
  });

  // Calculate sub total (base amount without tax)
  double get subTotal {
    if (gstType == 'Inclusive') {
      // Rate includes GST, so extract base amount
      return (rate / (1 + taxPercent / 100)) * quantity;
    } else {
      // Rate is exclusive, sub total is just rate * quantity
      return rate * quantity;
    }
  }

  // Calculate tax amount
  double get taxAmount {
    if (gstType == 'Inclusive') {
      // Tax is included in rate
      return (rate * quantity) - subTotal;
    } else {
      // Tax needs to be added
      return subTotal * (taxPercent / 100);
    }
  }

  // Calculate grand total
  double get grandTotal {
    if (gstType == 'Inclusive') {
      return rate * quantity;
    } else {
      return subTotal + taxAmount;
    }
  }
}

class _PurchaseOrderAddScreenState extends State<PurchaseOrderAddScreen> {
  String? _selectedVendor;
  List<PurchaseOrderItem> orderItems = [];
  double totalOrderAmount = 0.0;
  Map<int, TextEditingController> quantityControllers = {};
  Map<int, TextEditingController> rateControllers = {};
   GetBranchResponseModel? _selectedBranch;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PurchaseEntryController>().fetchAllVendor(context: context);
      context.read<BranchController>().getBranches(context: context);
    });
  }

  @override
  void dispose() {
    quantityControllers.values.forEach((controller) => controller.dispose());
    rateControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  void _addNewOrderItem() {
    setState(() {
      final index = orderItems.length;
      orderItems.add(PurchaseOrderItem(quantity: 1));
      quantityControllers[index] = TextEditingController(text: '1');
    });
  }

  void _removeOrderItem(int index) {
    setState(() {
      quantityControllers[index]?.dispose();
      rateControllers[index]?.dispose();
      quantityControllers.remove(index);
      rateControllers.remove(index);
      orderItems.removeAt(index);
      _calculateTotal();
    });
  }

  void _calculateTotal() {
    totalOrderAmount = orderItems.fold(
      0.0,
      (sum, item) => sum + item.grandTotal,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: CustomAppBar(
        title: "Add Purchase Order",
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: (_selectedBranch != null && _selectedVendor != null)
            ? _addNewOrderItem
            : () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please select branch and vendor first'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
        backgroundColor: (_selectedBranch != null && _selectedVendor != null)
            ? AppColors.primaryBlueColor
            : AppColors.primaryBlueColor.withOpacity(0.5),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      bottomNavigationBar: _buildBottomBar(width, height),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(width * 0.04),
          child: Column(
            children: [
              // Branch and Vendor Selection in one row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Branch Dropdown
                  Expanded(
                    child: Consumer<BranchController>(
                      builder: (context, branchController, _) {
                        return CustomDropdownWidget<GetBranchResponseModel>(
                          value: _selectedBranch,
                          items: branchController.branches,
                          labelText: 'Branch',
                          hintText: 'Select Branch',
                          isRequired: true,
                          itemDisplayName: (branch) => branch.branchName ?? 'Unknown Branch',
                          onChanged: (branch) {
                            setState(() {
                              _selectedBranch = branch;
                              // Fetch products for selected branch
                              if (branch != null && branch.id != null) {
                                log('Selected Branch: ${branch.branchName} (ID: ${branch.id})');
                                context.read<PurchaseEntryController>().fetchAllProductbyBranch(
                                  context: context,
                                  branchId: branch.id!,
                                );
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                  SizedBox(width: width * 0.03),
                  // Vendor Dropdown
                  Expanded(
                    child: Consumer<PurchaseEntryController>(
                      builder: (context, controller, _) {
                        final vendorNames = controller.getAllVendor
                            .map((vendor) => vendor.vendorName ?? '')
                            .where((name) => name.isNotEmpty)
                            .toList();

                        return CustomDropdownWidget<String>(
                          value: _selectedVendor,
                          items: vendorNames,
                          labelText: "Vendor",
                          hintText: "Select Vendor",
                          isRequired: true,
                          onChanged: (value) =>
                              setState(() => _selectedVendor = value),
                          validator: (value) =>
                              value == null ? "Vendor is required" : null,
                        );
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: height * 0.02),
              if (_selectedBranch != null && _selectedVendor != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppText(
                      text: "Order Items",
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ],
                ),
              SizedBox(height: height * 0.02),
              if (_selectedBranch != null && _selectedVendor != null)
                ...List.generate(
                  orderItems.length,
                  (index) => _buildOrderItemRow(index, width, height),
                ),
              if (_selectedBranch == null || _selectedVendor == null)
                SizedBox(
                  height: height * 0.3,
                  child: Center(
                    child: AppText(
                      text: "Select branch & vendor to add items",
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.mediumGrey,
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

  Widget _buildOrderItemRow(int index, double width, double height) {
    final item = orderItems[index];

    return Container(
      margin: EdgeInsets.only(bottom: height * 0.015),
      padding: EdgeInsets.all(width * 0.03),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.lightGrey, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item Number + Product Selection
          Row(
            spacing: width * 0.02,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.whiteColor,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.hintTextColor),
                ),
                width: width * 0.1,
                height: 40,
                child: Center(
                  child: AppText(
                    text: '${index + 1}',
                    style: appTextStyle(
                      13,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ),
              // Product Autocomplete
              Expanded(
                flex: 3,
                child: Consumer<PurchaseEntryController>(
                  builder: (context, controller, child) {
                    List<GetAllProduct> products = controller.getAllProductbyBranch;

                    return Autocomplete<Object>(
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty) {
                          return products;
                        }
                        return products.where((product) {
                          return ((product as dynamic).itemName ?? '')
                              .toLowerCase()
                              .contains(textEditingValue.text.toLowerCase());
                        });
                      },
                      displayStringForOption: (product) =>
                          (product as dynamic).itemName ?? '',
                      onSelected: (product) {
                        setState(() {
                          log("product rate : ${(product as dynamic).purchaseRate}");
                          log("product gstType : ${(product as dynamic).purchaseGstType}");
                          log("product tax : ${(product as dynamic).tax}");

                          item.productId = (product as dynamic).id;
                          item.productName = (product as dynamic).itemName;
                          item.rate = ((product as dynamic).purchaseRate ?? 0.0).toDouble();
                          item.gstType = (product as dynamic).purchaseGstType;
                          item.taxPercent = ((product as dynamic).tax ?? 0.0).toDouble();

                          // Initialize controllers with product values
                          rateControllers[index] =
                              TextEditingController(text: '${item.rate}');
                          quantityControllers[index]?.text = '1';

                          _calculateTotal();
                        });
                      },
                      fieldViewBuilder: (
                        context,
                        textEditingController,
                        focusNode,
                        onFieldSubmitted,
                      ) {
                        if (item.productId != null &&
                            textEditingController.text.isEmpty) {
                          final selectedProduct = products.any(
                            (p) => (p as dynamic).id == item.productId,
                          )
                              ? products.firstWhere(
                                  (p) =>
                                      (p as dynamic).id == item.productId,
                                )
                              : null;
                          if (selectedProduct != null) {
                            textEditingController.text =
                                (selectedProduct as dynamic).itemName ?? '';
                          }
                        }
                        return Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: TextField(
                            controller: textEditingController,
                            focusNode: focusNode,
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Select Item',
                              hintStyle: appTextStyle(
                                13,
                                FontWeight.w500,
                                AppColors.mediumGrey,
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: BorderSide(
                                  color: Colors.grey[300]!,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: BorderSide(
                                  color: Colors.grey[300]!,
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
                          ),
                        );
                      },
                      optionsViewBuilder: (context, onSelected, options) {
                        return Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 4,
                            child: Container(
                              constraints: BoxConstraints(maxHeight: 200),
                              width: MediaQuery.of(context).size.width * 0.5,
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
                                      child: AppText(
                                        text:
                                            (option as dynamic).itemName ?? '',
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
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.015),

          // Quantity, Rate and Delete Row
          Row(
            children: [
              // Quantity Field
              Expanded(
                flex: 2,
                child: Container(
                  height: 40,
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.whiteColor,
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: quantityControllers[index] ??=
                              TextEditingController(text: '${item.quantity}'),
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          decoration: InputDecoration(
                            hintText: "Qty",
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (value) {
                            final qty = int.tryParse(value);
                            if (qty != null && qty > 0) {
                              item.quantity = qty;
                              item.totalAmount = item.rate * item.quantity;
                              _calculateTotal();
                            }
                          },
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                item.quantity++;
                                quantityControllers[index]?.text =
                                    '${item.quantity}';
                                item.totalAmount = item.rate * item.quantity;
                                _calculateTotal();
                              });
                            },
                            child: Icon(
                              Icons.keyboard_arrow_up,
                              size: 14,
                              color: AppColors.primaryTextColor,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              if (item.quantity > 1) {
                                setState(() {
                                  item.quantity--;
                                  quantityControllers[index]?.text =
                                      '${item.quantity}';
                                  item.totalAmount = item.rate * item.quantity;
                                  _calculateTotal();
                                });
                              }
                            },
                            child: Icon(
                              Icons.keyboard_arrow_down,
                              size: 14,
                              color: AppColors.primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: width * 0.02),

              // Rate Field
              Expanded(
                flex: 2,
                child: Container(
                  height: 40,
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color:
                        item.productId != null ? Colors.white : Colors.grey[200],
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: item.productId != null
                      ? TextField(
                          controller: rateControllers[index],
                          keyboardType: TextInputType.numberWithOptions(
                              decimal: true),
                          textAlign: TextAlign.center,
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          decoration: InputDecoration(
                            hintText: "Rate",
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 8),
                          ),
                          onChanged: (value) {
                            final rate = double.tryParse(value) ?? 0.0;
                            item.rate = rate;
                            item.totalAmount = item.rate * item.quantity;
                            _calculateTotal();
                          },
                        )
                      : AppText(
                          text: '₹0.00',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.mediumGrey,
                          ),
                        ),
                ),
              ),
              SizedBox(width: width * 0.02),

              // Delete Button
              GestureDetector(
                onTap: () => _removeOrderItem(index),
                child: Image.asset(AppAssets.delete, width: width * 0.06),
              ),
            ],
          ),
          SizedBox(height: height * 0.015),

          // Amount Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Side - Gst Type & Sub Total
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppText(
                          text: 'GST Type: ',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.blackColor,
                          ),
                        ),
                        AppText(
                          text: item.gstType ?? '-',
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        AppText(
                          text: 'Sub Total: ',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.blackColor,
                          ),
                        ),
                        AppText(
                          text: '₹${item.subTotal.toStringAsFixed(2)}',
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.yellow,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Right Side - Tax Amount & Grand Total
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AppText(
                          text: 'Tax (${item.taxPercent.toStringAsFixed(0)}%): ',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.blackColor,
                          ),
                        ),
                        AppText(
                          text: '₹${item.taxAmount.toStringAsFixed(2)}',
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.yellow,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AppText(
                          text: 'Grand Total: ',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.blackColor,
                          ),
                        ),
                        AppText(
                          text: '₹${item.grandTotal.toStringAsFixed(2)}',
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(double width, double height) {
    final isEnabled = orderItems.isNotEmpty && _selectedVendor != null && _selectedBranch != null;
    
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.04,
        vertical: height * 0.015,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Consumer<PurchaseEntryController>(
          builder: (context, controller, _) {
            return Row(
              children: [
                // Total Amount Section
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: 'Total Amount',
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: 2),
                      AppText(
                        text: '₹${totalOrderAmount.toStringAsFixed(2)}',
                        style: appTextStyle(
                          18,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                // Submit Button
                GestureDetector(
                  onTap: isEnabled
                      ? () {
                          FocusScope.of(context).unfocus();
                          
                          // Calculate totals
                          final subTotal = orderItems.fold(0.0, (sum, item) => sum + item.subTotal);
                          final taxAmount = orderItems.fold(0.0, (sum, item) => sum + item.taxAmount);
                          final grandTotal = orderItems.fold(0.0, (sum, item) => sum + item.grandTotal);
                          
                          log("Order submitted with ${orderItems.length} items");
                          log("Sub Total: $subTotal");
                          log("Tax Amount: $taxAmount");
                          log("Grand Total: $grandTotal");

                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (context) => PurchaseOrderSubmit(
                              subTotal: subTotal.toStringAsFixed(2),
                              taxAmount: taxAmount.toStringAsFixed(2),
                              grandTotal: grandTotal.toStringAsFixed(2),
                              branchId: _selectedBranch!.id!,
                              vendorId: controller.getAllVendor.firstWhere(
                                (vendor) =>
                                    vendor.vendorName == _selectedVendor,
                              ).id!,
                              purchaseOrderItems: orderItems.map((item) {
                                return {
                                  "itemId": item.productId,
                                  "productName": item.productName,
                                  "quantity": item.quantity,
                                  "rate": item.rate,
                                  "purchaseGstType": item.gstType,
                                  "taxAmount": item.taxAmount,
                                  "grandTotal": item.grandTotal,
                                };
                              }).toList(),
                            ),
                          );
                        }
                      : null,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.06,
                      vertical: height * 0.015,
                    ),
                    decoration: BoxDecoration(
                      color: isEnabled
                          ? AppColors.primaryBlueColor
                          : AppColors.primaryBlueColor.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: Colors.white,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        AppText(
                          text: 'Submit Order',
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            Colors.white,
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
      ),
    );
  }
}