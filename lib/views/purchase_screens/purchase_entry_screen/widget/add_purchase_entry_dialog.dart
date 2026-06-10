import 'dart:developer';

import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/controller/purchase_entry_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/widget/submitDialog.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/GetAllProduct_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/CustomDropdownWidget.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AddPurchaseEntryDialog extends StatefulWidget {
  const AddPurchaseEntryDialog({super.key});

  @override
  State<AddPurchaseEntryDialog> createState() => _AddPurchaseEntryDialogState();
}

class PurchaseItem {
  int? productId;
  String? productName;
  int quantity;
  double purchaseRate;
  double saleRate;
  double mrp;
  double cost;
  double totalAmount;
  double tax;
  double discountPercent;
  String? purchaseGstType;
  bool saleTaxInclusive;
  bool purchaseTaxInclusive;

  PurchaseItem({
    this.productId,
    this.productName,
    this.quantity = 1,
    this.purchaseRate = 0.0,
    this.saleRate = 0.0,
    this.mrp = 0.0,
     this.cost = 0.0,
    this.totalAmount = 0.0,
    this.tax = 0.0,
    this.discountPercent = 0.0,
    this.purchaseGstType,
    this.saleTaxInclusive = true,
    this.purchaseTaxInclusive = true,
  });
}

class _AddPurchaseEntryDialogState extends State<AddPurchaseEntryDialog> {
  String? _selectedVendor;
  GetBranchResponseModel? _selectedBranch;
  List<PurchaseItem> purchaseItems = [];
  double totalPurchaseAmount = 0.0;
  Map<int, TextEditingController> quantityControllers = {};
  Map<int, TextEditingController> priceControllers = {};
  Map<int, TextEditingController> saleRateControllers = {};
  Map<int, TextEditingController> mrpControllers = {};
  Map<int, TextEditingController> discountControllers = {};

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
    priceControllers.values.forEach((controller) => controller.dispose());
    saleRateControllers.values.forEach((controller) => controller.dispose());
    mrpControllers.values.forEach((controller) => controller.dispose());
    discountControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  void _addNewPurchaseItem() {
    setState(() {
      final index = purchaseItems.length;
      purchaseItems.add(PurchaseItem(quantity: 0));
      quantityControllers[index] = TextEditingController(text: '');
    });
  }

  void _removePurchaseItem(int index) {
    setState(() {
      quantityControllers[index]?.dispose();
      quantityControllers.remove(index);
      priceControllers[index]?.dispose();
      priceControllers.remove(index);
      saleRateControllers[index]?.dispose();
      saleRateControllers.remove(index);
      mrpControllers[index]?.dispose();
      mrpControllers.remove(index);
      discountControllers[index]?.dispose();
      discountControllers.remove(index);
      purchaseItems.removeAt(index);
      _calculateTotal();
    });
  }

  /// Get filtered products based on selected branch
  /// Returns products fetched for the selected branch
  List<GetAllProduct> _getFilteredProducts(List<GetAllProduct> allProducts, List<GetAllProduct> branchProducts) {
    // Return branch-specific products if available, otherwise return all products
    return branchProducts.isNotEmpty ? branchProducts : allProducts;
  }

  void _calculateTotal() {
    totalPurchaseAmount = purchaseItems.fold(
      0.0,
      (sum, item) => sum + _getItemTotal(item),
    );
  }

  // Calculate Cost (base price before tax for inclusive, same as price for exclusive)
  double _getItemCost(PurchaseItem item) {
    if (item.purchaseTaxInclusive) {
      // For inclusive: Cost = Price / (1 + GST/100)
      return item.purchaseRate / (1 + item.tax / 100);
    } else {
      // For exclusive: Cost = Price
      return item.purchaseRate;
    }
  }

  // Calculate Cost Inc (price including tax)
  double _getItemCostInc(PurchaseItem item) {
    if (item.purchaseTaxInclusive) {
      // For inclusive: Cost Inc = Price (already includes tax)
      return item.purchaseRate;
    } else {
      // For exclusive: Cost Inc = Price * (1 + GST/100)
      return item.purchaseRate * (1 + item.tax / 100);
    }
  }

  // Calculate Gross (Cost * Quantity)
  double _getItemGross(PurchaseItem item) {
    return _getItemCost(item) * item.quantity;
  }

  // Calculate Discount Amount
  double _getItemDiscountAmount(PurchaseItem item) {
    return _getItemGross(item) * (item.discountPercent / 100);
  }

  // Calculate Taxable Amount (Gross - Discount)
  double _getItemTaxableAmount(PurchaseItem item) {
    return _getItemGross(item) - _getItemDiscountAmount(item);
  }

  // Calculate Tax Amount based on GST
  double _getItemTaxAmount(PurchaseItem item) {
    return _getItemTaxableAmount(item) * (item.tax / 100);
  }

  // Calculate Total (Taxable Amount + Tax Amount)
  double _getItemTotal(PurchaseItem item) {
    return _getItemTaxableAmount(item) + _getItemTaxAmount(item);
  }

  double _getTotalProductAmount() {
    return purchaseItems.fold(
      0.0,
      (sum, item) => sum + _getItemGross(item),
    );
  }

  double _getTotalTaxAmount() {
    return purchaseItems.fold(
      0.0,
      (sum, item) => sum + _getItemTaxAmount(item),
    );
  }

  double _getTotalDiscountAmount() {
    return purchaseItems.fold(
      0.0,
      (sum, item) => sum + _getItemDiscountAmount(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: CustomAppBar(
        title: "Add Purchase Entry",
        centerTitle: true,
       
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _selectedBranch != null
            ? _addNewPurchaseItem
            : () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please select a branch first'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
        backgroundColor: _selectedBranch != null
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

              // Branch and Vendor in one row
              Row(
                children: [
                  // Branch Dropdown
                  Expanded(
                    child: Consumer<BranchController>(
                      builder: (context, branchController, _) {
                        return CustomDropdownWidget<GetBranchResponseModel>(
                          value: _selectedBranch,
                          items: branchController.branches,
                          labelText: 'Branch',
                          hintText: 'Select',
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
                          hintText: "Select",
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

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Add Items List",
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),


               



            
              SizedBox(height: height * 0.02),
              ...List.generate(
                purchaseItems.length,
                (index) => _buildPurchaseItemRow(index, width, height),
              ),
            ],
          ),
        ),
      ),
    );
  }




  Widget _buildPurchaseItemRow(int index, double width, double height) {
    final item = purchaseItems[index];

    return Container(
      margin: EdgeInsets.only(bottom: height * 0.01),
      padding: EdgeInsets.all(width * 0.03),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.lightGrey, width: 2),
      ),
      child: Column(
        children: [
          // Row 1: Index, Item Name, Qty
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Index
              Container(
                decoration: BoxDecoration(
                  color: AppColors.whiteColor,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.hintTextColor),
                ),
                width: width * 0.08,
                height: 40,
                child: Center(
                  child: AppText(
                    text: '${index + 1}',
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ),
              SizedBox(width: width * 0.02),
              // Product Autocomplete (Item Name)
              Expanded(
                flex: 4,
                child: Consumer<PurchaseEntryController>(
                  builder: (context, controller, child) {
                    List<GetAllProduct> products = _getFilteredProducts(
                      controller.getAllProduct,
                      controller.getAllProductbyBranch,
                    );

                    log('Products count: ${products.length}, isLoading: ${controller.isLoading}, branchSelected: ${_selectedBranch != null}');

                    if (controller.isLoading && _selectedBranch != null) {
                      return Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        alignment: Alignment.center,
                        child: const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }

                    if (products.isEmpty && _selectedBranch != null) {
                      return Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        alignment: Alignment.center,
                        child: AppText(
                          text: 'No items available',
                          style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                        ),
                      );
                    }

                    if (products.isEmpty) {
                      return Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        alignment: Alignment.center,
                        child: AppText(
                          text: 'Select a branch first',
                          style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                        ),
                      );
                    }

                    return Autocomplete<GetAllProduct>(
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty) {
                          return products;
                        }
                        return products.where((product) {
                          return (product.itemName ?? '')
                              .toLowerCase()
                              .contains(textEditingValue.text.toLowerCase());
                        });
                      },
                      displayStringForOption: (product) => product.itemName ?? '',
                      onSelected: (product) {
                        setState(() {
                          log("product rate : ${product.purchaseRate}");

                          item.productId = product.id;
                          item.productName = product.itemName;
                          item.purchaseRate = (product.purchaseRate ?? 0.0).toDouble();
                          item.saleRate = (product.salesRate ?? 0.0).toDouble();
                          item.mrp = (product.mrp ?? 0.0).toDouble();
                          item.cost = (product.cost ?? 0.0).toDouble();
                          item.discountPercent = 0.0; // Initialize to 0
                          item.tax = (product.tax ?? 0.0).toDouble();
                          item.purchaseGstType = product.purchaseGstType;
                          item.saleTaxInclusive = product.salesInclusive ?? true;
                          item.purchaseTaxInclusive = product.purchaseInclusive ?? true;

                          // Initialize controllers with product values
                          priceControllers[index] = TextEditingController(text: '${item.purchaseRate}');
                          saleRateControllers[index] = TextEditingController(text: '${item.saleRate}');
                          mrpControllers[index] = TextEditingController(text: '${item.mrp}');
                          discountControllers[index] = TextEditingController(text: '0');

                          // Set quantity to 1 if it's 0 or empty
                          if (item.quantity == 0) {
                            item.quantity = 1;
                            quantityControllers[index]?.text = '1';
                          }

                          _calculateTotal();
                        });
                      },
                      fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                        if (item.productId != null && textEditingController.text.isEmpty) {
                          final selectedProduct = products.any((p) => p.id == item.productId)
                              ? products.firstWhere((p) => p.id == item.productId)
                              : null;
                          if (selectedProduct != null) {
                            textEditingController.text = selectedProduct.itemName ?? '';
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
                            style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                            decoration: InputDecoration(
                              hintText: 'Item Name',
                              hintStyle: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: BorderSide(color: Colors.grey[300]!),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: BorderSide(color: Colors.grey[300]!),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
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
                                itemBuilder: (context, idx) {
                                  final option = options.elementAt(idx) as GetAllProduct;
                                  return InkWell(
                                    onTap: () => onSelected(option),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                      child: AppText(
                                        text: option.itemName ?? '',
                                        style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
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
              SizedBox(width: width * 0.02),
              // Quantity
              Expanded(
                flex: 2,
                child: Container(
                  height: 40,
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.whiteColor,
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: quantityControllers[index] ??= TextEditingController(text: '${item.quantity}'),
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                          decoration: InputDecoration(
                            hintText: "Qty",
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (value) {
                            final qty = int.tryParse(value);
                            if (qty != null && qty > 0) {
                              setState(() {
                                item.quantity = qty;
                                item.totalAmount = item.purchaseRate * item.quantity;
                                _calculateTotal();
                              });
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
                                quantityControllers[index]?.text = '${item.quantity}';
                                item.totalAmount = item.purchaseRate * item.quantity;
                                _calculateTotal();
                              });
                            },
                            child: Icon(Icons.keyboard_arrow_up, size: 14, color: AppColors.primaryTextColor),
                          ),
                          GestureDetector(
                            onTap: () {
                              if (item.quantity > 1) {
                                setState(() {
                                  item.quantity--;
                                  quantityControllers[index]?.text = '${item.quantity}';
                                  item.totalAmount = item.purchaseRate * item.quantity;
                                  _calculateTotal();
                                });
                              }
                            },
                            child: Icon(Icons.keyboard_arrow_down, size: 14, color: AppColors.primaryTextColor),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: width * 0.02),
              // Delete Button
              GestureDetector(
                onTap: () => _removePurchaseItem(index),
                child: Image.asset(AppAssets.delete, width: width * 0.06),
              ),
            ],
          ),

          SizedBox(height: height * 0.015),

          // Row 2: Rate, Sale Rate, MRP, Discount %
          Row(
            children: [
              // Rate
              Expanded(
                child: _buildEditableField(
                  label: 'Rate',
                  controller: priceControllers[index] ??= TextEditingController(text: '0'),
                  enabled: item.productId != null,
                  onChanged: (value) {
                    setState(() {
                      item.purchaseRate = double.tryParse(value) ?? 0.0;
                      _calculateTotal();
                    });
                  },
                ),
              ),
              SizedBox(width: width * 0.02),
              // Sale Rate
              Expanded(
                child: _buildEditableField(
                  label: 'Sale Rate',
                  controller: saleRateControllers[index] ??= TextEditingController(text: '0'),
                  enabled: item.productId != null,
                  onChanged: (value) {
                    setState(() {
                      item.saleRate = double.tryParse(value) ?? 0.0;
                    });
                  },
                ),
              ),
              SizedBox(width: width * 0.02),
              // MRP
              Expanded(
                child: _buildEditableField(
                  label: 'MRP',
                  controller: mrpControllers[index] ??= TextEditingController(text: '0'),
                  enabled: item.productId != null,
                  onChanged: (value) {
                    setState(() {
                      item.mrp = double.tryParse(value) ?? 0.0;
                    });
                  },
                ),
              ),
              SizedBox(width: width * 0.02),
              // Discount %
              Expanded(
                child: _buildEditableField(
                  label: 'Disc %',
                  controller: discountControllers[index] ??= TextEditingController(text: '0'),
                  enabled: item.productId != null,
                  onChanged: (value) {
                    setState(() {
                      item.discountPercent = double.tryParse(value) ?? 0.0;
                      _calculateTotal();
                    });
                  },
                ),
              ),
            ],
          ),

          SizedBox(height: height * 0.015),

          // Row 3: Summary Info
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                   
                   
                   
                    AppText(
                      text: 'Cost : ₹${_getItemTaxableAmount(item).toStringAsFixed(2)}',
                      style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                    SizedBox(height: height * 0.004),
                     AppText(
                      text: 'Cost Inc : ₹${_getItemTotal(item).toStringAsFixed(2)}',
                      style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                      SizedBox(height: height * 0.004),
                     AppText(
                      text: 'Gross : ₹${_getItemGross(item).toStringAsFixed(2)}',
                      style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                   
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppText(
                      text: 'GST : ${item.tax}%',
                      style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                    SizedBox(height: height * 0.004),
                    AppText(
                      text: 'Tax Amount : ₹${_getItemTaxAmount(item).toStringAsFixed(2)}',
                      style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                    SizedBox(height: height * 0.004),
                   
                    AppText(
                      text: 'Discount : ₹${_getItemDiscountAmount(item).toStringAsFixed(2)}',
                      style: appTextStyle(12, FontWeight.w600, AppColors.redColor),
                    ),
                     SizedBox(height: height * 0.004),
                    AppText(
                      text: 'Total : ₹${_getItemTotal(item).toStringAsFixed(2)}',
                      style: appTextStyle(12, FontWeight.w700, Colors.green),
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

  Widget _buildEditableField({
    required String label,
    required TextEditingController controller,
    required bool enabled,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: label,
          style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
        ),
        SizedBox(height: 4),
        Container(
          height: 36,
          decoration: BoxDecoration(
            color: enabled ? Colors.white : Colors.grey[200],
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(6),
          ),
          child: TextField(
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            ),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(double width, double height) {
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
            // Find the selected vendor's ID
            int? selectedVendorId;
            if (_selectedVendor != null) {
              final vendor = controller.getAllVendor.firstWhere(
                (v) => v.vendorName == _selectedVendor,
                orElse: () => null as dynamic,
              );
              selectedVendorId = vendor.id;
            }

            final isEnabled = selectedVendorId != null && purchaseItems.isNotEmpty && _selectedBranch != null;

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
                        text: '₹${totalPurchaseAmount.toStringAsFixed(2)}',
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
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (context) => Submitdialog(
                              branchId: _selectedBranch!.id!,
                              vendorId: selectedVendorId!,
                              totalPurchaseAmount: _getTotalProductAmount(),
                              totalPurchaseTaxAmount: _getTotalTaxAmount(),
                              totalDiscountAmount: _getTotalDiscountAmount(),
                              subtotalAmount: totalPurchaseAmount,
                              purchaseItems: purchaseItems
                                  .where((item) => item.productId != null)
                                  .map((item) => {
                                        'itemId': item.productId,
                                        'itemName': item.productName, // For display in success screen
                                        'quantity': item.quantity,
                                        'rate': item.purchaseRate,
                                        'saleRate': item.saleRate,
                                        'mrp': item.mrp,
                                        'tax': item.tax, // For display in success screen
                                        'discountPercent': item.discountPercent,
                                        'saleTaxInclusive': item.saleTaxInclusive,
                                        'purchaseTaxInclusive': item.purchaseTaxInclusive,
                                      })
                                  .toList(),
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
                          text: 'Submit Entry',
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


