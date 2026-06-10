import 'dart:developer';

import 'package:accounting_flutter/model/request_model/master_request_model/add_customers_request_model.dart';
import 'package:accounting_flutter/model/request_model/quatation_request_model.dart'
    as quotation_model;
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/controller/quatation_controller.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Right-side cart panel for tablet landscape Quotation view.
/// Integrates customer selection, cart items, remarks, summary, and submit.
class QuotationTabletCartPanel extends StatefulWidget {
  final bool isFromEdit;
  final int? branchId;

  const QuotationTabletCartPanel({
    super.key,
    this.isFromEdit = false,
    this.branchId,
  });

  @override
  State<QuotationTabletCartPanel> createState() =>
      _QuotationTabletCartPanelState();
}

class _QuotationTabletCartPanelState extends State<QuotationTabletCartPanel> {
  final TextEditingController _remarksController = TextEditingController();
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _init();
      });
    }
  }

  void _init() {
    final customerController =
        Provider.of<CustomerController>(context, listen: false);
    if (customerController.allCustomers.isEmpty) {
      customerController.getCustomers(context: context, showLoader: false);
    }
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  // ── Submit Quotation ────────────────────────────────────────────────────

  Future<void> _submitQuotation(
      BuildContext context, QuatationController controller) async {
    if (controller.selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a customer'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (controller.totalCartItems == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add items to the cart'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final cartItems = controller.quotationCart.values.toList();

    final items = cartItems.map((item) {
      return quotation_model.Items(
        itemId: item.itemId,
        variantId:
            (item.variantId != null && item.variantId != 0) ? item.variantId : null,
        quantity: item.quantity,
        rate: item.rate,
        tax: item.tax,
        amount: item.totalAmount,
      );
    }).toList();

    final requestData = quotation_model.QuatationRequestModel(
      customerId: controller.selectedCustomerId ?? 0,
      branchId: controller.selectedBranchId ?? widget.branchId ?? 0,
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
        Navigator.pop(context);
      }
    }
  }

  // ── Quick Add Customer ──────────────────────────────────────────────────

  void _showQuickAddCustomerDialog(QuatationController quotationController) {
    final nameController = TextEditingController();
    final mobileController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.person_add_rounded,
                color: AppColors.primaryBlueColor, size: 22),
            const SizedBox(width: 10),
            const Text('Quick Add Customer',
                style:
                    TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Customer Name *',
                  hintText: 'Enter name',
                  labelStyle:
                      TextStyle(fontSize: 13, color: AppColors.primaryBlueColor),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Name is required';
                  }
                  if (value.trim().length < 2) return 'At least 2 characters';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: mobileController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 10,
                decoration: InputDecoration(
                  labelText: 'Mobile Number *',
                  hintText: 'Enter mobile',
                  labelStyle:
                      TextStyle(fontSize: 13, color: AppColors.primaryBlueColor),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Mobile is required';
                  }
                  if (value.trim().length < 10) return 'Must be 10 digits';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Cancel',
                style: TextStyle(
                    color: AppColors.hintTextColor,
                    fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext);
                await _addQuickCustomer(
                  nameController.text.trim(),
                  mobileController.text.trim(),
                  quotationController,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Add',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _addQuickCustomer(String name, String mobile,
      QuatationController quotationController) async {
    final customerController =
        Provider.of<CustomerController>(context, listen: false);

    await customerController.addCustomer(
      context: context,
      customerData: AddCustomersRequestModel(
        name: name,
        mobileNumber: mobile,
        branchId: quotationController.selectedBranchId ?? widget.branchId ?? 0,
      ),
    );

    final newCustomer =
        customerController.allCustomers.where((c) {
      return (c as dynamic).name == name &&
          (c as dynamic).mobileNumber == mobile;
    }).firstOrNull;

    if (newCustomer != null && mounted) {
      quotationController.setSelectedCustomer(
        (newCustomer as dynamic).name,
        customerId: (newCustomer as dynamic).id,
      );
    }
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Consumer<QuatationController>(
      builder: (context, controller, child) {
        final cartItems = controller.quotationCart.values.toList();
        final subtotal = controller.getCartSubtotal();
        final taxAmount = controller.getCartTotalTax();
        final total = controller.totalQuotationAmount;

        final canSubmit = controller.totalCartItems > 0 &&
            controller.selectedCustomer != null;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
                left: BorderSide(color: Colors.grey.shade200, width: 1)),
          ),
          child: Column(
            children: [
              // ── Header: Customer Selection ─────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                      bottom:
                          BorderSide(color: Colors.grey.shade200, width: 1)),
                ),
                child: Row(
                  children: [
                    Expanded(
                        child: _buildCustomerDropdown(controller)),
                    const SizedBox(width: 8),
                    _buildQuickAddButton(controller),
                  ],
                ),
              ),

              // ── Scrollable content ─────────────────────────────────────
              Expanded(
                child: cartItems.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.description_outlined,
                                size: 48,
                                color: Colors.grey.shade300),
                            const SizedBox(height: 8),
                            AppText(
                              text: "Add items to quotation",
                              style: appTextStyle(14, FontWeight.w500,
                                  AppColors.hintTextColor),
                            ),
                          ],
                        ),
                      )
                    : ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          // Cart items
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            itemCount: cartItems.length,
                            separatorBuilder: (_, __) => Divider(
                                height: 1, color: Colors.grey.shade200),
                            itemBuilder: (context, index) {
                              final cartItem = cartItems[index];
                              return _buildCartItemRow(
                                  controller, cartItem, index + 1);
                            },
                          ),

                          Divider(
                              height: 1, color: Colors.grey.shade300),

                          // Remarks Section
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                            child: _buildRemarksSection(controller),
                          ),

                          // Summary Section
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(12, 10, 12, 12),
                            child: _buildSummarySection(
                                subtotal, taxAmount, total),
                          ),
                        ],
                      ),
              ),

              // ── Bottom: Submit button ──────────────────────────────────
              _buildBottomSection(controller, total, canSubmit),
            ],
          ),
        );
      },
    );
  }

  // ── Cart Item Row ───────────────────────────────────────────────────────

  Widget _buildCartItemRow(
      QuatationController controller, dynamic cartItem, int index) {
    final double price =
        cartItem.gstInSalesRate > 0 ? cartItem.gstInSalesRate : cartItem.rate;
    final double quantity = cartItem.quantity;
    final int cartId = cartItem.cartId;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            child: AppText(
              text: '$index',
              style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: cartItem.itemName.toString().capitalizeFirst(),
                  style: appTextStyle(
                      13, FontWeight.w600, AppColors.primaryTextColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // Editable price field
                SizedBox(
                  width: 100,
                  height: 28,
                  child: TextFormField(
                    key: ValueKey('qprice_$cartId'),
                    initialValue: price.toStringAsFixed(2),
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    decoration: InputDecoration(
                      prefixText: '\u20b9 ',
                      prefixStyle: appTextStyle(11, FontWeight.w600,
                          AppColors.primaryTextColor),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide:
                            BorderSide(color: AppColors.hintTextColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide:
                            BorderSide(color: AppColors.hintTextColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide:
                            BorderSide(color: AppColors.primaryBlueColor),
                      ),
                    ),
                    style: appTextStyle(
                        11, FontWeight.w600, AppColors.primaryBlueColor),
                    onChanged: (value) {
                      final newPrice = double.tryParse(value);
                      if (newPrice != null && newPrice > 0) {
                        final inclusivePrice = cartItem.tax > 0
                            ? newPrice * (1 + cartItem.tax / 100)
                            : newPrice;
                        controller.updateCartItemRate(
                          cartId: cartId,
                          newRate: inclusivePrice,
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          // Qty controls
          _qtyButton(Icons.remove,
              () => controller.removeFromQuotationCart(cartId)),
          Container(
            constraints: const BoxConstraints(minWidth: 28),
            alignment: Alignment.center,
            child: AppText(
              text: quantity % 1 == 0
                  ? quantity.toInt().toString()
                  : quantity.toStringAsFixed(1),
              style: appTextStyle(
                  13, FontWeight.w700, AppColors.primaryTextColor),
            ),
          ),
          _qtyButton(Icons.add, () {
            controller.setQuotationItemQuantity(cartId, quantity + 1);
          }),
          const SizedBox(width: 8),
          // Total price
          AppText(
            text:
                '\u20b9${(price * quantity).toStringAsFixed(2)}',
            style: appTextStyle(
                13, FontWeight.w700, AppColors.primaryTextColor),
          ),
          // Delete button
          GestureDetector(
            onTap: () => controller.removeCartItemCompletely(cartId),
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Icon(Icons.close, size: 16, color: AppColors.redColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 14, color: AppColors.primaryTextColor),
      ),
    );
  }

  // ── Customer Dropdown ───────────────────────────────────────────────────

  Widget _buildCustomerDropdown(QuatationController quotationController) {
    return Consumer<CustomerController>(
      builder: (context, customerController, child) {
        final customers = customerController.allCustomers
            .where((c) => (c as dynamic).name != null &&
                ((c as dynamic).name as String).isNotEmpty)
            .toList();

        return Autocomplete<Object>(
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (textEditingValue.text.isEmpty) return customers;
            return customers.where((customer) {
              return ((customer as dynamic).name ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(textEditingValue.text.toLowerCase());
            });
          },
          displayStringForOption: (customer) =>
              (customer as dynamic).name ?? '',
          onSelected: (customer) {
            quotationController.setSelectedCustomer(
              (customer as dynamic).name,
              customerId: (customer as dynamic).id,
            );
          },
          fieldViewBuilder:
              (context, textEditingController, focusNode, onFieldSubmitted) {
            // Pre-fill if customer already selected
            if (quotationController.selectedCustomer != null &&
                textEditingController.text.isEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (textEditingController.text.isEmpty) {
                  textEditingController.text =
                      quotationController.selectedCustomer ?? '';
                }
              });
            }
            // Clear if customer was deselected
            if (quotationController.selectedCustomer == null &&
                textEditingController.text.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                textEditingController.clear();
              });
            }
            return Container(
              height: 38,
              decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8)),
              child: TextField(
                controller: textEditingController,
                focusNode: focusNode,
                style: appTextStyle(
                    12, FontWeight.w500, AppColors.primaryTextColor),
                decoration: InputDecoration(
                  hintText: 'Search Customer *',
                  hintStyle: appTextStyle(
                      12, FontWeight.w500, AppColors.mediumGrey),
                  prefixIcon:
                      Icon(Icons.search, size: 18, color: AppColors.mediumGrey),
                  suffixIcon: quotationController.selectedCustomer != null
                      ? GestureDetector(
                          onTap: () {
                            quotationController.setSelectedCustomer(null,
                                customerId: null);
                            textEditingController.clear();
                          },
                          child: Icon(Icons.clear,
                              size: 16, color: AppColors.mediumGrey),
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                          BorderSide(color: Colors.grey.shade300)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                          BorderSide(color: Colors.grey.shade300)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                        color: AppColors.primaryBlueColor, width: 1.5),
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
                  constraints:
                      const BoxConstraints(maxHeight: 200, maxWidth: 350),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            border: index < options.length - 1
                                ? Border(
                                    bottom: BorderSide(
                                        color: Colors.grey.shade200,
                                        width: 0.5))
                                : null,
                          ),
                          child: AppText(
                            text: (option as dynamic).name ?? '',
                            style: appTextStyle(13, FontWeight.w500,
                                AppColors.primaryTextColor),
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

  Widget _buildQuickAddButton(QuatationController quotationController) {
    return GestureDetector(
      onTap: () => _showQuickAddCustomerDialog(quotationController),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: AppColors.primaryBlueColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primaryBlueColor, width: 1),
        ),
        child: Icon(Icons.person_add_rounded,
            color: AppColors.primaryBlueColor, size: 20),
      ),
    );
  }

  // ── Remarks Section ─────────────────────────────────────────────────────

  Widget _buildRemarksSection(QuatationController controller) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.note_alt_rounded,
                  size: 16, color: AppColors.primaryBlueColor),
              const SizedBox(width: 8),
              AppText(
                  text: 'Remarks (Optional)',
                  style: appTextStyle(
                      13, FontWeight.w600, AppColors.primaryTextColor)),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _remarksController,
            maxLines: 2,
            style: appTextStyle(
                12, FontWeight.w500, AppColors.primaryTextColor),
            decoration: InputDecoration(
              hintText: 'Add any notes or remarks...',
              hintStyle: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
              filled: true,
              fillColor: Colors.grey.shade50,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 10),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.primaryBlueColor),
              ),
            ),
            onChanged: (value) => controller.setRemarks(value),
          ),
        ],
      ),
    );
  }

  // ── Summary Section ─────────────────────────────────────────────────────

  Widget _buildSummarySection(
      double subtotal, double taxAmount, double total) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _summaryRow('Subtotal', '\u20b9${subtotal.toStringAsFixed(2)}'),
          const SizedBox(height: 6),
          _summaryRow('Tax', '\u20b9${taxAmount.toStringAsFixed(2)}'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, color: Colors.grey.shade200),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryTextColor),
              ),
              Text(
                '\u20b9${total.toStringAsFixed(2)}',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryBlueColor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600)),
        Text(value,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1D26))),
      ],
    );
  }

  // ── Bottom Section ──────────────────────────────────────────────────────

  Widget _buildBottomSection(
      QuatationController controller, double total, bool canSubmit) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.grey.shade200,
              offset: const Offset(0, -2),
              blurRadius: 4),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Items & Qty summary row
          Row(
            children: [
              AppText(
                text: "Items: ${controller.totalCartItems.toString().padLeft(2, '0')}",
                style:
                    appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
              ),
              const SizedBox(width: 12),
              Container(
                  width: 1, height: 16, color: AppColors.hintTextColor),
              const SizedBox(width: 12),
              AppText(
                text: controller.totalCartQuantity % 1 == 0
                    ? "Qty: ${controller.totalCartQuantity.toInt().toString().padLeft(2, '0')}"
                    : "Qty: ${controller.totalCartQuantity.toStringAsFixed(2)}",
                style:
                    appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
              ),
              const Spacer(),
              AppText(
                text: '\u20b9 ${total.toStringAsFixed(0)}/-',
                style:
                    appTextStyle(16, FontWeight.w800, AppColors.primaryTextColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
              height: 1,
              color: AppColors.hintTextColor.withOpacity(0.4)),
          const SizedBox(height: 10),
          // Create Quotation Button
          GestureDetector(
            onTap: canSubmit
                ? () async {
                    FocusScope.of(context).unfocus();
                    await _submitQuotation(context, controller);
                  }
                : null,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: canSubmit
                    ? AppColors.primaryBlueColor
                    : Colors.grey.shade400,
                borderRadius: BorderRadius.circular(12),
                boxShadow: canSubmit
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
                  text: controller.selectedCustomer == null
                      ? 'Select Customer to Create'
                      : 'Create Quotation',
                  style:
                      appTextStyle(14, FontWeight.w700, AppColors.whiteColor),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
