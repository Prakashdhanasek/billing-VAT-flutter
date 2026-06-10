import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/helper/receipt_data_helper.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_data_model.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_customers_request_model.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:flutter/services.dart';
import 'package:accounting_flutter/views/sales_screens/local_sales_screen/controller/add_local_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/local_sales_screen/controller/local_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/local_sales_screen/controller/local_sales_invoice_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/sale_invoice_screen.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Right-side cart panel for tablet landscape POS view.
/// Integrates all billing functionality (payment, tax, discount, hold, generate bill).
class LocalSalesTabletCartPanel extends StatefulWidget {
  final bool isFromEdit;
  final bool isFromHeldCart;
  final int? heldCartId;

  const LocalSalesTabletCartPanel({
    super.key,
    this.isFromEdit = false,
    this.isFromHeldCart = false,
    this.heldCartId,
  });

  @override
  State<LocalSalesTabletCartPanel> createState() =>
      _LocalSalesTabletCartPanelState();
}

class _LocalSalesTabletCartPanelState extends State<LocalSalesTabletCartPanel> {
  final TextEditingController _cashReceivedController = TextEditingController();
  final TextEditingController _invoiceDiscountController =
      TextEditingController();
  final ThermalPrintService _thermalPrintService = ThermalPrintService();
  bool _initialized = false;

  // Customer state
  int? _selectedCustomerId;
  bool _isWalkIn = true;

  // Track which cart items are expanded to show sale rate / discount
  final Set<int> _expandedCartItems = {};
  final Map<int, bool> _serialExpanded = {};

  @override
  void initState() {
    super.initState();
    _thermalPrintService.init();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _initBilling();
      });
    }
  }

  void _initBilling() {
    final saleCtrl = Provider.of<LocalSaleController>(context, listen: false);

    saleCtrl.initBillingState(
      customerId: null,
      isWalkIn: true,
      branchId: saleCtrl.selectedBranchId,
    );

    // Fetch customers
    final customerController = Provider.of<CustomerController>(
      context,
      listen: false,
    );
    if (customerController.allCustomers.isEmpty) {
      customerController.getCustomers(context: context, showLoader: false);
    }

    saleCtrl.fetchPermissions(context: context, showLoader: false);

    final paymentServicesController = Provider.of<PaymentServicesController>(
      context,
      listen: false,
    );
    paymentServicesController
        .fetchPaymentServices(
          context: context,
          branchId: saleCtrl.branchId,
          showLoader: false,
        )
        .then(
          (_) => _setDefaultPaymentMethod(paymentServicesController, saleCtrl),
        );

    final generalSettingsController = Provider.of<GeneralSettingsController>(
      context,
      listen: false,
    );
    generalSettingsController.fetchGeneralSettings(context: context);
  }

  void _setDefaultPaymentMethod(
    PaymentServicesController paymentController,
    LocalSaleController saleCtrl,
  ) {
    if (paymentController.cash) {
      saleCtrl.setSelectedPaymentMethod("Cash");
    } else if (paymentController.card) {
      saleCtrl.setSelectedPaymentMethod("Card");
    } else if (paymentController.upi) {
      saleCtrl.setSelectedPaymentMethod("UPI");
    } else if (paymentController.credit) {
      saleCtrl.setSelectedPaymentMethod("Credit");
    } else if (paymentController.split) {
      saleCtrl.setSelectedPaymentMethod("Split Payment");
    }
  }

  @override
  void dispose() {
    _cashReceivedController.dispose();
    _invoiceDiscountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LocalSaleController>(
      builder: (context, controller, child) {
        final cartItems = controller.cart;
        final subtotal = controller.subtotalAmount;
        final taxAmount = controller.totalTax;
        final total = controller.totalAmount;
        final discount = controller.totalDiscount;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              left: BorderSide(color: Colors.grey.shade200, width: 1),
            ),
          ),
          child: Column(
            children: [
              // Header - Customer Selection
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(child: _buildCustomerDropdown()),
                    const SizedBox(width: 8),
                    _buildQuickAddButton(),
                    const SizedBox(width: 8),
                    _buildWalkInButton(),
                  ],
                ),
              ),

              // Scrollable content: cart items + billing options
              Expanded(
                child: cartItems.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shopping_cart_outlined,
                              size: 48,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 8),
                            AppText(
                              text: "Add items to cart",
                              style: appTextStyle(
                                14,
                                FontWeight.w500,
                                AppColors.hintTextColor,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(0),
                        children: [
                          // Cart items
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            itemCount: cartItems.length,
                            separatorBuilder: (_, __) =>
                                Divider(height: 1, color: Colors.grey.shade200),
                            itemBuilder: (context, index) {
                              final cartItem = cartItems.values.elementAt(
                                index,
                              );
                              return _buildCartItemRow(
                                context,
                                controller,
                                cartItem,
                                index + 1,
                              );
                            },
                          ),

                          Divider(height: 1, color: Colors.grey.shade300),

                          // Tax Type Toggle
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                            child: _buildTaxTypeSection(controller),
                          ),

                          // Invoice Discount
                          if (controller.canApplyInvoiceDiscount())
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                              child: _buildInvoiceDiscountSection(controller),
                            ),

                          // Payment Methods
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                            child: _buildPaymentSection(controller, total),
                          ),
                        ],
                      ),
              ),

              // Bottom: billing summary + action buttons
              _buildBottomSection(
                controller,
                subtotal,
                taxAmount,
                total,
                discount,
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Cart Item Row ──────────────────────────────────────────────────────

  Widget _buildCartItemRow(
    BuildContext context,
    LocalSaleController controller,
    LocalCartItem cartItem,
    int index,
  ) {
    final itemName = _getCartItemName(cartItem);
    final totalPrice = cartItem.totalPrice;
    final quantity = cartItem.quantity;
    final cartId = cartItem.cartId ?? cartItem.item.id;
    final isExpanded = cartId != null && _expandedCartItems.contains(cartId);
    final showExpandable =
        controller.canUpdatePriceInBill() || controller.canManageDiscount();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          // Main row - tappable to expand
          GestureDetector(
            onTap: showExpandable
                ? () {
                    setState(() {
                      if (cartId != null) {
                        if (_expandedCartItems.contains(cartId)) {
                          _expandedCartItems.remove(cartId);
                        } else {
                          _expandedCartItems.clear();
                          _expandedCartItems.add(cartId);
                        }
                      }
                    });
                  }
                : null,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    child: AppText(
                      text: '$index',
                      style: appTextStyle(
                        12,
                        FontWeight.w600,
                        AppColors.mediumGrey,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: AppText(
                                text: itemName.capitalizeFirst(),
                                style: appTextStyle(
                                  13,
                                  FontWeight.w600,
                                  AppColors.primaryTextColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (showExpandable)
                              Icon(
                                isExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                size: 16,
                                color: AppColors.mediumGrey,
                              ),
                          ],
                        ),
                        // Show compact info when collapsed
                        if (!isExpanded &&
                            (cartItem.discount > 0 ||
                                (cartItem.customPrice != null &&
                                    cartItem.customPrice! > 0)))
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              children: [
                                if (cartItem.customPrice != null &&
                                    cartItem.customPrice! > 0)
                                  AppText(
                                    text:
                                        'Rate: \u20b9${cartItem.unitPrice.toStringAsFixed(2)}',
                                    style: appTextStyle(
                                      10,
                                      FontWeight.w500,
                                      AppColors.primaryBlueColor,
                                    ),
                                  ),
                                if (cartItem.customPrice != null &&
                                    cartItem.customPrice! > 0 &&
                                    cartItem.discount > 0)
                                  AppText(
                                    text: '  |  ',
                                    style: appTextStyle(
                                      10,
                                      FontWeight.w400,
                                      AppColors.hintTextColor,
                                    ),
                                  ),
                                if (cartItem.discount > 0)
                                  AppText(
                                    text:
                                        'Disc: ${cartItem.discount}% (-\u20b9${cartItem.discountAmount.toStringAsFixed(2)})',
                                    style: appTextStyle(
                                      10,
                                      FontWeight.w500,
                                      Colors.red,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  _qtyButton(
                    Icons.remove,
                    () => controller.removeFromCart(
                      cartItem.cartId ?? cartItem.item.id,
                    ),
                  ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 28),
                    alignment: Alignment.center,
                    child: AppText(
                      text: quantity % 1 == 0
                          ? quantity.toInt().toString()
                          : quantity.toStringAsFixed(1),
                      style: appTextStyle(
                        13,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  _qtyButton(
                    Icons.add,
                    () => controller.incrementCartItem(
                      cartItem.cartId,
                      branchNegativeStockEntry:
                          controller.branchNegativeStockEntry,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppText(
                    text: '\u20b9${totalPrice.toStringAsFixed(2)}',
                    style: appTextStyle(
                      13,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      if (cartId != null) {
                        final currentQty = controller.getItemQuantity(cartId);
                        for (int i = 0; i < currentQty; i++) {
                          controller.removeFromCart(cartId);
                        }
                        _expandedCartItems.remove(cartId);
                        _serialExpanded.remove(cartId);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: AppColors.redColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Expandable section: Sale Rate + Discount
          if (isExpanded) _buildExpandedFields(controller, cartItem),

          if (cartItem.item.serialNumberAvailable == true)
            _buildSerialNumbersSection(
              controller: controller,
              cartItem: cartItem,
            ),
        ],
      ),
    );
  }

  Widget _buildSerialNumbersSection({
    required LocalSaleController controller,
    required LocalCartItem cartItem,
  }) {
    final cartKey = cartItem.cartId ?? cartItem.item.id;
    if (cartKey == null) return const SizedBox.shrink();

    final availableSerials = controller.getAvailableSerialNumbersForCartItem(
      cartKey,
    );
    final selectedSerials = controller.getSelectedSerialNumbers(cartKey);
    final requiredQty = cartItem.quantity.toInt().clamp(0, 999);
    final expanded = _serialExpanded[cartKey] ?? false;

    return Container(
      margin: const EdgeInsets.only(left: 24, top: 4, bottom: 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _serialExpanded[cartKey] = !expanded;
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
          if (expanded) ...[
            const SizedBox(height: 8),
            if (availableSerials.isEmpty)
              Text(
                'No serial numbers available for this item',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.red.shade600,
                ),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: availableSerials.map((serial) {
                  final isSelected = selectedSerials.contains(serial);
                  return GestureDetector(
                    onTap: () {
                      final next = List<String>.from(selectedSerials);
                      if (isSelected) {
                        next.remove(serial);
                      } else {
                        if (next.length >= requiredQty) {
                          _showError(
                            'Only $requiredQty serial number(s) can be selected',
                          );
                          return;
                        }
                        next.add(serial);
                      }
                      controller.updateCartItemSerialNumbers(cartKey, next);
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
    );
  }

  /// Expanded fields showing Sale Rate and Discount for a cart item
  Widget _buildExpandedFields(
    LocalSaleController controller,
    LocalCartItem cartItem,
  ) {
    final cartId = cartItem.cartId ?? cartItem.item.id;
    return Container(
      margin: const EdgeInsets.only(left: 24, top: 4, bottom: 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          // Sale Rate field
          if (controller.canUpdatePriceInBill())
            Row(
              children: [
                AppText(
                  text: 'Rate:',
                  style: appTextStyle(
                    11,
                    FontWeight.w500,
                    AppColors.mediumGrey,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 100,
                  height: 30,
                  child: TextFormField(
                    key: ValueKey('rate_$cartId'),
                    initialValue: cartItem.unitPrice.toStringAsFixed(2),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    decoration: InputDecoration(
                      prefixText: '\u20b9 ',
                      prefixStyle: appTextStyle(
                        11,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: AppColors.hintTextColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: AppColors.hintTextColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                        ),
                      ),
                    ),
                    style: appTextStyle(
                      11,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                    onChanged: (value) {
                      final newPrice = double.tryParse(value);
                      if (newPrice != null && newPrice > 0) {
                        controller.updateItemPrice(cartId, newPrice);
                      }
                    },
                  ),
                ),
              ],
            ),

          if (controller.canUpdatePriceInBill() &&
              controller.canManageDiscount())
            const SizedBox(height: 8),

          // Discount field
          if (controller.canManageDiscount())
            Row(
              children: [
                AppText(
                  text: 'Disc:',
                  style: appTextStyle(
                    11,
                    FontWeight.w500,
                    AppColors.mediumGrey,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 80,
                  height: 30,
                  child: TextFormField(
                    key: ValueKey('discount_$cartId'),
                    initialValue: cartItem.discount > 0
                        ? cartItem.discount.toString()
                        : '',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      hintText: '0',
                      suffixText: '%',
                      suffixStyle: appTextStyle(
                        10,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: AppColors.hintTextColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: AppColors.hintTextColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                        ),
                      ),
                    ),
                    style: appTextStyle(
                      11,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    onChanged: (value) {
                      final disc = double.tryParse(value) ?? 0.0;
                      controller.updateDiscount(cartId, disc);
                    },
                  ),
                ),
                if (cartItem.discount > 0) ...[
                  const SizedBox(width: 6),
                  AppText(
                    text:
                        '(-\u20b9${cartItem.discountAmount.toStringAsFixed(2)})',
                    style: appTextStyle(10, FontWeight.w500, Colors.red),
                  ),
                ],
              ],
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

  // ── Customer Selection ─────────────────────────────────────────────────

  void _notifyCustomerChange() {
    final controller = Provider.of<LocalSaleController>(context, listen: false);
    controller.setCustomerInfo(_selectedCustomerId, _isWalkIn);
  }

  Widget _buildCustomerDropdown() {
    return Consumer<CustomerController>(
      builder: (context, controller, child) {
        final customers = controller.allCustomers;
        return Autocomplete<Object>(
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (textEditingValue.text.isEmpty) return customers;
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
              _notifyCustomerChange();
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
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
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
                      12,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search Customer',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 18,
                        color: AppColors.mediumGrey,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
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
                  constraints: const BoxConstraints(
                    maxHeight: 200,
                    maxWidth: 350,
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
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
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: AppColors.primaryBlueColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primaryBlueColor, width: 1),
        ),
        child: Icon(
          Icons.person_add_rounded,
          color: AppColors.primaryBlueColor,
          size: 20,
        ),
      ),
    );
  }

  Widget _buildWalkInButton() {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        setState(() {
          _isWalkIn = true;
          _selectedCustomerId = null;
          _notifyCustomerChange();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: _isWalkIn ? AppColors.primaryBlueColor : AppColors.lightGrey,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primaryBlueColor, width: 1),
        ),
        child: AppText(
          text: "Walk In",
          style: appTextStyle(
            12,
            FontWeight.w500,
            _isWalkIn ? AppColors.whiteColor : AppColors.primaryBlueColor,
          ),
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
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.person_add_rounded,
              color: AppColors.primaryBlueColor,
              size: 22,
            ),
            const SizedBox(width: 10),
            const Text(
              'Quick Add Customer',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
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
                  labelStyle: TextStyle(
                    fontSize: 13,
                    color: AppColors.primaryBlueColor,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty)
                    return 'Name is required';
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
                  labelStyle: TextStyle(
                    fontSize: 13,
                    color: AppColors.primaryBlueColor,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty)
                    return 'Mobile is required';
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
            child: Text(
              'Cancel',
              style: TextStyle(
                color: AppColors.hintTextColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext);
                await _addQuickCustomer(
                  nameController.text.trim(),
                  mobileController.text.trim(),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Add',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addQuickCustomer(String name, String mobile) async {
    final customerController = Provider.of<CustomerController>(
      context,
      listen: false,
    );
    final saleCtrl = Provider.of<LocalSaleController>(context, listen: false);

    await customerController.addCustomer(
      context: context,
      customerData: AddCustomersRequestModel(
        name: name,
        mobileNumber: mobile,
        branchId: saleCtrl.branchId,
      ),
    );

    // Find the newly added customer
    final newCustomer = customerController.allCustomers.where((c) {
      return (c as dynamic).name == name &&
          (c as dynamic).mobileNumber == mobile;
    }).firstOrNull;

    if (newCustomer != null && mounted) {
      setState(() {
        _selectedCustomerId = (newCustomer as dynamic).id;
        _isWalkIn = false;
        _notifyCustomerChange();
      });
    }
  }

  // ── Tax Type Toggle ────────────────────────────────────────────────────

  Widget _buildTaxTypeSection(LocalSaleController controller) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 18,
            color: AppColors.primaryBlueColor,
          ),
          const SizedBox(width: 8),
          Text(
            'Tax:',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _taxPill(
                  'GST',
                  controller.taxType == 'GST',
                  () => controller.setTaxType('GST'),
                ),
                _taxPill(
                  'IGST',
                  controller.taxType == 'IGST',
                  () => controller.setTaxType('IGST'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _taxPill(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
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

  // ── Invoice Discount ───────────────────────────────────────────────────

  Widget _buildInvoiceDiscountSection(LocalSaleController controller) {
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
              Icon(
                Icons.discount_rounded,
                size: 16,
                color: AppColors.primaryBlueColor,
              ),
              const SizedBox(width: 8),
              AppText(
                text: 'Invoice Discount',
                style: appTextStyle(
                  13,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              const Spacer(),
              if (controller.invoiceDiscountPercent > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '- \u20b9${controller.invoiceDiscountAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: TextField(
                    controller: _invoiceDiscountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Discount %',
                      hintStyle: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 13,
                        fontWeight: FontWeight.normal,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: InputBorder.none,
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Icon(
                          Icons.percent,
                          size: 16,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      suffixIconConstraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 18,
                      ),
                    ),
                    onChanged: (value) {
                      controller.setInvoiceDiscountPercent(
                        double.tryParse(value) ?? 0.0,
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _discountChip('5%', 5.0, controller),
              const SizedBox(width: 4),
              _discountChip('10%', 10.0, controller),
              const SizedBox(width: 4),
              _discountChip('15%', 15.0, controller),
            ],
          ),
          if (controller.invoiceDiscountPercent > 0) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${controller.invoiceDiscountPercent.toStringAsFixed(1)}% discount applied',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      controller.clearInvoiceDiscount();
                      _invoiceDiscountController.clear();
                    },
                    child: Text(
                      'Clear',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.red.shade600,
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

  Widget _discountChip(
    String label,
    double value,
    LocalSaleController controller,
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(6),
          border: isSelected ? null : Border.all(color: Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  // ── Payment Section ────────────────────────────────────────────────────

  Widget _buildPaymentSection(LocalSaleController controller, double total) {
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
              Icon(
                Icons.payment_rounded,
                size: 16,
                color: Colors.green.shade600,
              ),
              const SizedBox(width: 8),
              AppText(
                text: 'Payment Method',
                style: appTextStyle(
                  13,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Consumer<PaymentServicesController>(
            builder: (context, paymentController, child) {
              final paymentMethod = controller.selectedPaymentMethod;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (paymentController.cash)
                        _paymentChip(
                          title: "Cash",
                          icon: Icons.money_rounded,
                          isSelected: paymentMethod == "Cash",
                          onTap: () =>
                              controller.setSelectedPaymentMethod("Cash"),
                        ),
                      if (paymentController.card)
                        _paymentChip(
                          title: "Card",
                          icon: Icons.credit_card_rounded,
                          isSelected: paymentMethod == "Card",
                          onTap: () =>
                              controller.setSelectedPaymentMethod("Card"),
                        ),
                      if (paymentController.upi)
                        _paymentChip(
                          title: "UPI",
                          icon: Icons.qr_code_rounded,
                          isSelected: paymentMethod == "UPI",
                          onTap: () =>
                              controller.setSelectedPaymentMethod("UPI"),
                        ),
                      if (paymentController.credit)
                        _paymentChip(
                          title: "Credit",
                          icon: Icons.account_balance_wallet_rounded,
                          isSelected: paymentMethod == "Credit",
                          onTap: () =>
                              controller.setSelectedPaymentMethod("Credit"),
                        ),
                      if (paymentController.split)
                        _paymentChip(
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
                  if (paymentMethod == "Cash")
                    Consumer<GeneralSettingsController>(
                      builder: (context, gsc, child) {
                        final branchId = controller.branchId;
                        final settings = gsc.getGeneralSettings.isNotEmpty
                            ? gsc.getGeneralSettings.firstWhere(
                                (s) => s.branchId == branchId,
                                orElse: () => gsc.getGeneralSettings.first,
                              )
                            : null;
                        final showCashReceived =
                            settings?.showCashReceived ?? false;
                        final showCashBalance =
                            settings?.showCashBalance ?? false;
                        if (showCashReceived || showCashBalance) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: _buildCashReceivedSection(
                              total,
                              controller,
                              showCashReceived: showCashReceived,
                              showCashBalance: showCashBalance,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),

                  // Credit info
                  if (paymentMethod == "Credit") ...[
                    const SizedBox(height: 12),
                    Consumer<CustomerController>(
                      builder: (context, customerController, child) {
                        final selectedId = controller.customerId;
                        if (selectedId == null || controller.isWalkIn) {
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.orange.shade700,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Select a customer for credit payment',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.orange.shade800,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        final customer = customerController.allCustomers
                            .where((c) => c.id == selectedId)
                            .firstOrNull;
                        if (customer == null) return const SizedBox.shrink();
                        final outstanding = customer.outstandingBalance ?? 0;
                        final creditLimit = customer.creditLimit ?? 0;
                        final available = creditLimit - outstanding.toDouble();
                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Column(
                            children: [
                              _creditRow('Customer', customer.name ?? ''),
                              const SizedBox(height: 4),
                              _creditRow(
                                'Outstanding',
                                '\u20b9${outstanding.toStringAsFixed(2)}',
                                valueColor: outstanding > 0
                                    ? Colors.red.shade600
                                    : Colors.green.shade600,
                              ),
                              const SizedBox(height: 4),
                              _creditRow(
                                'Credit Limit',
                                '\u20b9${creditLimit.toStringAsFixed(2)}',
                              ),
                              if (creditLimit > 0) ...[
                                const SizedBox(height: 4),
                                _creditRow(
                                  'Available Credit',
                                  '\u20b9${available.toStringAsFixed(2)}',
                                  valueColor: available > 0
                                      ? Colors.green.shade600
                                      : Colors.red.shade600,
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ],

                  // Split payment summary
                  if (paymentMethod == "Split Payment" &&
                      controller.splitPayments.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildSplitPaymentSummary(total, controller),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _creditRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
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

  Widget _paymentChip({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    AppColors.primaryBlueColor,
                    AppColors.primaryBlueColor.withOpacity(0.8),
                  ],
                )
              : null,
          color: isSelected ? null : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : Colors.grey.shade600,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Cash Received ──────────────────────────────────────────────────────

  Widget _buildCashReceivedSection(
    double total,
    LocalSaleController controller, {
    bool showCashReceived = true,
    bool showCashBalance = true,
  }) {
    final balance = controller.cashBalance;
    final hasInput = controller.hasCashInput;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primaryBlueColor.withOpacity(0.3)),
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
                  13,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: AppText(
                  text: "Total: \u20b9${total.toStringAsFixed(2)}",
                  style: appTextStyle(
                    11,
                    FontWeight.w600,
                    AppColors.primaryBlueColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showCashReceived)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "Cash Received",
                        style: appTextStyle(
                          11,
                          FontWeight.w500,
                          AppColors.hintTextColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _cashReceivedController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        decoration: InputDecoration(
                          prefixText: '\u20b9 ',
                          prefixStyle: appTextStyle(
                            14,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                          hintText: '0.00',
                          hintStyle: appTextStyle(
                            14,
                            FontWeight.w400,
                            AppColors.hintTextColor,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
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
                        onChanged: (value) => controller.setCashReceived(
                          double.tryParse(value) ?? 0.0,
                        ),
                      ),
                    ],
                  ),
                ),
              if (showCashReceived && showCashBalance) const SizedBox(width: 8),
              if (showCashBalance)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "Balance",
                        style: appTextStyle(
                          11,
                          FontWeight.w500,
                          AppColors.hintTextColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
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
                                    ? '\u20b9 ${balance.toStringAsFixed(2)}'
                                    : '-\u20b9 ${balance.abs().toStringAsFixed(2)}')
                              : '\u20b9 0.00',
                          style: appTextStyle(
                            14,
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
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: controller.getQuickAmountSuggestions().map((
                  suggestion,
                ) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _quickAmountButton(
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

  Widget _quickAmountButton(
    double amount,
    String label,
    LocalSaleController controller,
  ) {
    final isSelected = controller.cashReceived == amount;
    return GestureDetector(
      onTap: () {
        controller.setCashReceived(amount);
        _cashReceivedController.text = amount.toStringAsFixed(0);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : AppColors.whiteColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : Colors.grey.shade400,
          ),
        ),
        child: AppText(
          text: label,
          style: appTextStyle(
            10,
            FontWeight.w600,
            isSelected ? AppColors.whiteColor : AppColors.primaryTextColor,
          ),
        ),
      ),
    );
  }

  // ── Split Payment Summary ──────────────────────────────────────────────

  Widget _buildSplitPaymentSummary(
    double total,
    LocalSaleController controller,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primaryBlueColor.withOpacity(0.2)),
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
                    size: 16,
                    color: AppColors.primaryBlueColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "Payment Breakdown",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => _showSplitPaymentDialog(total, controller),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 14,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...controller.splitPayments.asMap().entries.map((entry) {
            final index = entry.key;
            final payment = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(
                    _getPaymentIcon(payment['paymentMethod']),
                    size: 14,
                    color: AppColors.primaryBlueColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      payment['paymentMethod'],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  Text(
                    "\u20b9${payment['amount'].toStringAsFixed(0)}",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => controller.removeSplitPayment(index),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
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

  // ── Bottom Section (Summary + Buttons) ─────────────────────────────────

  Widget _buildBottomSection(
    LocalSaleController controller,
    double subtotal,
    double taxAmount,
    double total,
    double discount,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            offset: const Offset(0, -2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Summary row
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    _miniLabel('Sub:', '\u20b9${subtotal.toStringAsFixed(2)}'),
                    if (discount > 0) ...[
                      _miniDivider(),
                      _miniLabel(
                        'Disc:',
                        '-\u20b9${discount.toStringAsFixed(2)}',
                        valueColor: Colors.green[700]!,
                      ),
                    ],
                    _miniDivider(),
                    _miniLabel('Tax:', '\u20b9${taxAmount.toStringAsFixed(2)}'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppText(
                text: '\u20b9${total.toStringAsFixed(2)}',
                style: appTextStyle(
                  17,
                  FontWeight.w800,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(height: 1, color: Colors.grey.shade300),
          const SizedBox(height: 8),
          // Action buttons
          Row(
            children: [
              // Hold
              Expanded(
                child: GestureDetector(
                  onTap: controller.cart.isEmpty
                      ? null
                      : () => _onHoldSale(controller),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.pause_circle_outline_rounded,
                          size: 16,
                          color: AppColors.primaryBlueColor,
                        ),
                        const SizedBox(width: 6),
                        AppText(
                          text: 'Hold',
                          style: appTextStyle(
                            13,
                            FontWeight.w700,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Generate Bill
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: controller.cart.isEmpty
                      ? null
                      : () => _onGenerateBill(
                          controller,
                          subtotal,
                          taxAmount,
                          total,
                        ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: controller.cart.isEmpty
                          ? Colors.grey.shade300
                          : AppColors.primaryBlueColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: AppText(
                        text: 'Generate Bill',
                        style: appTextStyle(13, FontWeight.w700, Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniLabel(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(
          text: label,
          style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
        ),
        const SizedBox(width: 4),
        AppText(
          text: value,
          style: appTextStyle(
            12,
            FontWeight.w700,
            valueColor ?? AppColors.primaryTextColor,
          ),
        ),
      ],
    );
  }

  Widget _miniDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SizedBox(
        height: 14,
        child: VerticalDivider(color: Colors.grey.shade400, thickness: 1),
      ),
    );
  }

  // ── Hold Sale Action ───────────────────────────────────────────────────

  Future<void> _onHoldSale(LocalSaleController controller) async {
    if (controller.cart.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.pause_circle_outline_rounded,
              color: AppColors.primaryBlueColor,
              size: 24,
            ),
            const SizedBox(width: 10),
            const Text(
              'Hold Sale',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to hold this sale? You can resume it later.',
          style: TextStyle(fontSize: 14, color: AppColors.mediumGrey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: AppColors.hintTextColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Confirm Hold',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final addLocalSaleController = Provider.of<AddLocalSaleController>(
      context,
      listen: false,
    );
    bool success;

    if (widget.heldCartId != null) {
      success = await addLocalSaleController.updateHeldSale(
        context: context,
        heldCartId: widget.heldCartId!,
        customerId: controller.isWalkIn ? null : controller.customerId,
        branchId: controller.branchId,
        cartItems: controller.cart,
        paymentMethod: controller.selectedPaymentMethod,
      );
    } else {
      success = await addLocalSaleController.holdSale(
        context: context,
        customerId: controller.isWalkIn ? null : controller.customerId,
        branchId: controller.branchId,
        cartItems: controller.cart,
        paymentMethod: controller.selectedPaymentMethod,
      );
    }

    if (success && mounted) {
      controller.clearCart();
      _cashReceivedController.clear();
      _invoiceDiscountController.clear();
      _expandedCartItems.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Sale held successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  // ── Generate Bill Action ───────────────────────────────────────────────

  Future<void> _onGenerateBill(
    LocalSaleController controller,
    double subtotal,
    double taxAmount,
    double total,
  ) async {
    if (controller.cart.isEmpty) return;

    // Validate customer
    if (controller.customerId == null && !controller.isWalkIn) {
      _showError('Please select a customer or choose Walk-In option');
      return;
    }

    // Credit requires customer
    if (controller.selectedPaymentMethod == "Credit" &&
        (controller.customerId == null || controller.isWalkIn)) {
      _showError('Credit payment requires a customer to be selected');
      return;
    }

    // Split validation
    if (controller.selectedPaymentMethod == "Split Payment" &&
        controller.splitPayments.isEmpty)
      return;

    // Cash validation
    final generalSettingsController = Provider.of<GeneralSettingsController>(
      context,
      listen: false,
    );
    final branchId = controller.branchId;
    final settings = generalSettingsController.getGeneralSettings.isNotEmpty
        ? generalSettingsController.getGeneralSettings.firstWhere(
            (s) => s.branchId == branchId,
            orElse: () => generalSettingsController.getGeneralSettings.first,
          )
        : null;
    final showCashReceived = settings?.showCashReceived ?? false;
    final printPreviewScreen = settings?.printPreviewScreen ?? true;

    if (controller.selectedPaymentMethod == "Cash" &&
        showCashReceived &&
        controller.cashReceived <= 0) {
      _showError('Please enter the cash received amount');
      return;
    }

    if (controller.selectedPaymentMethod == "Cash" &&
        showCashReceived &&
        !controller.isCashSufficient) {
      _showError(
        'Cash received (\u20b9${controller.cashReceived.toStringAsFixed(2)}) is less than total amount (\u20b9${total.toStringAsFixed(2)})',
      );
      return;
    }

    // Stock validation (only when negative stock entry is disabled)
    if (!controller.branchNegativeStockEntry) {
      final insufficientItems = <Map<String, dynamic>>[];
      for (final LocalCartItem in controller.cart.values) {
        final allowItemLevel = LocalCartItem.item.negativeStockEntry ?? false;
        if (allowItemLevel) continue;
        final available = LocalCartItem.item.stock ?? 0.0;
        if (LocalCartItem.quantity > available) {
          insufficientItems.add({
            'name': LocalCartItem.item.itemName ?? 'Item',
            'available': available,
            'required': LocalCartItem.quantity,
          });
        }
      }
      if (insufficientItems.isNotEmpty) {
        _showInsufficientStockDialog(insufficientItems);
        return;
      }
    }

    // Validate serial number selection for serial-tracked items
    final serialValidationError = controller.validateSerialNumbersForSale();
    if (serialValidationError != null) {
      _showError(serialValidationError);
      return;
    }

    final addLocalSaleController = Provider.of<AddLocalSaleController>(
      context,
      listen: false,
    );

    final response = await addLocalSaleController.addPosSale(
      context: context,
      customerId: controller.isWalkIn ? null : controller.customerId,
      branchId: controller.branchId,
      taxType: controller.taxType,
      cartItems: controller.cart,
      paymentMethod: controller.selectedPaymentMethod,
      splitPayments: controller.splitPayments,
      subtotal: subtotal,
      tax: taxAmount,
      total: total,
      cashGiven:
          controller.selectedPaymentMethod == "Cash" &&
              controller.cashReceived > 0
          ? controller.cashReceived
          : null,
      invoiceDiscountPercent: controller.invoiceDiscountPercent,
      quotationId: controller.quotationId,
    );

    if (response != null && mounted) {
      log('Response received: $response');
      final cashReceivedAmount =
          controller.selectedPaymentMethod == "Cash" &&
              controller.cashReceived > 0
          ? controller.cashReceived
          : null;
      final balanceGivenAmount = cashReceivedAmount != null
          ? (cashReceivedAmount - total > 0 ? cashReceivedAmount - total : null)
          : null;
      final billNo = response['billNo']?.toString();
      log('Bill No: $billNo');

      if (OfflineManager.isOffline || response['message'] == 'Saved offline') {
        // Offline: print receipt from cart data
        log('Offline sale - printing from cart data');
        final cartSnapshot = Map<int, LocalCartItem>.from(controller.cart);
        final paymentMethod = controller.selectedPaymentMethod;
        final invoiceDiscount = controller.invoiceDiscountPercent;

        await _printOfflineReceipt(
          cartItems: cartSnapshot,
          subtotal: subtotal,
          taxAmount: taxAmount,
          total: total,
          paymentMethod: paymentMethod,
          invoiceDiscountPercent: invoiceDiscount,
          billNo: billNo,
          cashReceived: cashReceivedAmount,
          balanceGiven: balanceGivenAmount,
          showCashReceived: showCashReceived,
          showCashBalance: settings?.showCashBalance ?? false,
        );

        controller.clearCart();
        _cashReceivedController.clear();
        _invoiceDiscountController.clear();
        _expandedCartItems.clear();
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      } else if (billNo != null) {
        controller.clearCart();
        _cashReceivedController.clear();
        _invoiceDiscountController.clear();
        _expandedCartItems.clear();
        if (printPreviewScreen) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SaleInvoiceScreen(
                invoiceId: billNo,
                cashReceived: cashReceivedAmount,
                balanceGiven: balanceGivenAmount,
              ),
            ),
          );
        } else {
          await _fetchAndPrintReceipt(billNo);
        }
      } else {
        log('Sale failed - no bill number returned');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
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
            Text(
              'Insufficient Stock',
              style: appTextStyle(
                16,
                FontWeight.w700,
                AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: items.map((item) {
              final available = (item['available'] as double);
              final required_ = (item['required'] as double);
              final availStr = available % 1 == 0
                  ? '${available.toInt()}'
                  : available.toStringAsFixed(1);
              final reqStr = required_ % 1 == 0
                  ? '${required_.toInt()}'
                  : required_.toStringAsFixed(1);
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
                            style: appTextStyle(
                              13,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Available: $availStr, Required: $reqStr',
                            style: appTextStyle(
                              12,
                              FontWeight.w500,
                              Colors.red,
                            ),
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
            child: Text(
              'OK',
              style: appTextStyle(
                14,
                FontWeight.w600,
                AppColors.primaryBlueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Print Helpers ──────────────────────────────────────────────────────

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

  Future<void> _fetchAndPrintReceipt(String billNo) async {
    _showPrintingDialog();
    try {
      final invoiceController = Provider.of<LocalSalesInvoiceController>(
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

      if (mounted) Navigator.of(context).pop();

      if (invoice == null) {
        _showResultSnackBar(
          message: 'Bill #$billNo created! Could not fetch for printing.',
          isSuccess: true,
        );
        return;
      }

      if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
        _showResultSnackBar(
          message: 'Bill #$billNo created! No printer connected.',
          isSuccess: true,
        );
        return;
      }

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
                    branchMap['address'].toString().isNotEmpty)
                  parts.add(branchMap['address'].toString());
                if (branchMap['city'] != null &&
                    branchMap['city'].toString().isNotEmpty)
                  parts.add(branchMap['city'].toString());
                if (branchMap['state'] != null &&
                    branchMap['state'].toString().isNotEmpty)
                  parts.add(branchMap['state'].toString());
                if (branchMap['pincode'] != null &&
                    branchMap['pincode'].toString().isNotEmpty)
                  parts.add(branchMap['pincode'].toString());
                if (parts.isNotEmpty) branchAddress = parts.join(', ');
              }
            }
          }
        }
      } catch (e) {
        log('Error fetching branch details for receipt: $e');
      }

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

      final template = _getReceiptTemplate(templateController);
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
              'Bill created! Print failed: ${printResult.message ?? "Unknown error"}',
          isSuccess: false,
        );
      }
    } catch (e) {
      log('Error in direct print: $e');
      if (mounted) Navigator.of(context).pop();
      _showResultSnackBar(
        message: 'Bill created! Print error occurred.',
        isSuccess: false,
      );
    }
  }

  Future<void> _printOfflineReceipt({
    required Map<int, LocalCartItem> cartItems,
    required double subtotal,
    required double taxAmount,
    required double total,
    required String paymentMethod,
    required double invoiceDiscountPercent,
    String? billNo,
    double? cashReceived,
    double? balanceGiven,
    bool showCashReceived = false,
    bool showCashBalance = false,
  }) async {
    _showPrintingDialog();

    final saleCtrl = Provider.of<LocalSaleController>(context, listen: false);

    try {
      final companyController = Provider.of<CompanySettingsController>(
        context,
        listen: false,
      );
      final templateController = Provider.of<ReceiptTemplateController>(
        context,
        listen: false,
      );

      // Load receipt template settings from local DB
      await templateController.fetchSelectedTemplateSettings(
        context: context,
        showLoader: false,
      );

      var storeDetails = companyController.getStoreDetails.isNotEmpty
          ? companyController.getStoreDetails.first
          : null;

      // Fallback: load store details from local DB if company controller is empty
      if (storeDetails == null) {
        try {
          final dao = StoreDataDao(AppDatabase.instance);
          final store = await dao.getFirstStore();
          if (store != null) {
            storeDetails = GetStoreDetails(
              id: store.id,
              adminId: store.adminId,
              storeName: store.storeName,
              businessType: store.businessType,
              phone: store.phone,
              email: store.email,
              address: store.address,
              city: store.city,
              state: store.state,
              gstin: store.gstin,
              logo: store.logo,
            );
          }
        } catch (e) {
          log('Error loading store from DB: $e');
        }
      }

      String? branchName;
      String? branchAddress;
      if (saleCtrl.branchId != null) {
        final dao = StoreDataDao(AppDatabase.instance);
        final branch = await dao.getBranch(saleCtrl.branchId!);
        if (branch != null) {
          branchName = branch.branchName;
          final parts = <String>[];
          if (branch.address != null && branch.address!.isNotEmpty)
            parts.add(branch.address!);
          if (branch.city != null && branch.city!.isNotEmpty)
            parts.add(branch.city!);
          if (branch.state != null && branch.state!.isNotEmpty)
            parts.add(branch.state!);
          if (branch.pincode != null && branch.pincode!.isNotEmpty)
            parts.add(branch.pincode!);
          if (parts.isNotEmpty) branchAddress = parts.join(', ');
        }
      }

      final invoiceNumber =
          billNo ?? 'OFF-${DateTime.now().millisecondsSinceEpoch}';

      // Lookup HSN codes from local DB for all cart items
      final itemDao = ItemDao(AppDatabase.instance);
      final hsnMap = <int, String?>{};
      for (final c in cartItems.values) {
        final itemId = c.item.id;
        if (itemId != null && !hsnMap.containsKey(itemId)) {
          try {
            final dbItem = await itemDao.getById(itemId);
            hsnMap[itemId] = dbItem.hsnCode;
          } catch (_) {}
        }
      }

      final receiptItems = cartItems.values.map((c) {
        final mrp = (c.item.mrp ?? c.unitPrice).toDouble();
        final rate = c.unitPrice;
        final qty = c.quantity;
        final savings = (mrp - rate) * qty;

        String itemName = c.item.itemName ?? 'Unknown Item';
        if (c.variantId != null && c.item.variants != null) {
          final variant = c.item.variants!
              .where((v) => v.id == c.variantId)
              .toList();
          if (variant.isNotEmpty && variant.first.name != null) {
            itemName = '$itemName (${variant.first.name})';
          }
        }

        return ReceiptItemData(
          name: itemName,
          hsnCode: hsnMap[c.item.id],
          quantity: qty,
          mrp: mrp,
          rate: rate,
          amount: c.totalPrice,
          discountPercent: c.discount,
          discountAmount: c.discountAmount,
          taxPercent: (c.item.tax ?? 0).toDouble(),
          taxAmount: c.taxAmount,
          savings: savings > 0 ? savings : 0.0,
        );
      }).toList();

      final totalMrp = cartItems.values.fold(
        0.0,
        (sum, c) => sum + ((c.item.mrp ?? c.unitPrice).toDouble() * c.quantity),
      );
      final totalDiscount = cartItems.values.fold(
        0.0,
        (sum, c) => sum + c.discountAmount,
      );
      final invoiceDiscountAmount =
          (subtotal + taxAmount) * invoiceDiscountPercent / 100;

      List<ReceiptPaymentDetail>? splitPayments;
      if (paymentMethod == 'Split Payment') {
        splitPayments = saleCtrl.splitPayments.map((p) {
          return ReceiptPaymentDetail(
            method: p['paymentMethod'] as String,
            amount: (p['amount'] as num).toDouble(),
          );
        }).toList();
      }

      // Resolve logo path for offline
      String? logoPath;
      final logoSource = storeDetails?.logo;
      if (logoSource != null && logoSource.isNotEmpty) {
        logoPath = logoSource.startsWith('http') || logoSource.startsWith('/')
            ? logoSource
            : '${ApiEndpoint.baseUrl}$logoSource';
      }
      // Fallback: try getting logo from local DB if company controller didn't have it
      if (logoPath == null) {
        try {
          final dao = StoreDataDao(AppDatabase.instance);
          final store = await dao.getFirstStore();
          if (store?.logo != null && store!.logo!.isNotEmpty) {
            logoPath =
                store.logo!.startsWith('http') || store.logo!.startsWith('/')
                ? store.logo
                : '${ApiEndpoint.baseUrl}${store.logo}';
          }
        } catch (_) {}
      }

      // Generate barcode and QR code data for offline receipt
      final barcodeData = ReceiptDataHelper.generateBarcodeData(
        storeCode: 'BLX',
        billNo: invoiceNumber,
        date: DateTime.now(),
        total: total,
      );
      final storeName = storeDetails?.storeName ?? 'Store';
      final qrCodeData =
          'upi://pay?pa=store@upi&pn=${Uri.encodeComponent(storeName)}&am=${total.toStringAsFixed(2)}&tn=$invoiceNumber';

      final receiptData = ReceiptData(
        storeName: storeDetails?.storeName,
        storeAddress: branchAddress,
        storePhone: storeDetails?.phone,
        storeEmail: storeDetails?.email,
        gstNumber: storeDetails?.gstin,
        branchName: branchName,
        invoiceNumber: invoiceNumber,
        invoiceDate: DateTime.now(),
        items: receiptItems,
        subtotal: subtotal,
        totalMrp: totalMrp,
        totalSavings: totalMrp - (subtotal + taxAmount),
        discountAmount: totalDiscount,
        invoiceDiscountAmount: invoiceDiscountAmount,
        invoiceDiscountPercent: invoiceDiscountPercent,
        taxAmount: taxAmount,
        total: total,
        taxType: saleCtrl.taxType,
        cgstAmount: taxAmount / 2,
        sgstAmount: taxAmount / 2,
        paymentMethod: paymentMethod,
        splitPayments: splitPayments,
        amountReceived: cashReceived,
        changeAmount: balanceGiven,
        logoPath: logoPath,
        barcodeData: barcodeData,
        qrCodeData: qrCodeData,
      );

      if (mounted) Navigator.of(context).pop();

      if (!await _thermalPrintService.hasAnyPrinterAvailable()) {
        _showResultSnackBar(
          message: 'Sale saved offline! No printer connected.',
          isSuccess: true,
        );
        return;
      }

      final template = _getReceiptTemplate(templateController);
      final printResult = await _thermalPrintService.printReceiptSmart(
        receiptData: receiptData,
        template: template,
      );

      if (printResult.success) {
        _showResultSnackBar(
          message: 'Sale saved & printed successfully!',
          isSuccess: true,
        );
      } else {
        _showResultSnackBar(
          message:
              'Sale saved! Print failed: ${printResult.message ?? "Unknown error"}',
          isSuccess: false,
        );
      }
    } catch (e) {
      log('Error in offline print: $e');
      if (mounted) Navigator.of(context).pop();
      _showResultSnackBar(
        message: 'Sale saved offline! Print error occurred.',
        isSuccess: false,
      );
    }
  }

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
      final apiHeader = apiSettings.header;

      final updatedItemConfig = template.itemConfig.copyWith(
        showHsn: itemColumns?.showHsn ?? template.itemConfig.showHsn,
        showMrp:
            itemColumns?.showMrp ??
            apiSettings.showMrp ??
            template.itemConfig.showMrp,
        showRate: itemColumns?.showRate ?? template.itemConfig.showRate,
      );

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

  // ── Split Payment Dialog ───────────────────────────────────────────────

  void _showSplitPaymentDialog(
    double totalAmount,
    LocalSaleController saleCtrl,
  ) {
    final TextEditingController amountController = TextEditingController();
    String selectedMethod = "Cash";
    String? creditError;
    List<Map<String, dynamic>> tempPayments = List.from(saleCtrl.splitPayments);

    final paymentController = Provider.of<PaymentServicesController>(
      context,
      listen: false,
    );

    List<String> availableMethods = [];
    if (paymentController.cash) availableMethods.add("Cash");
    if (paymentController.card) availableMethods.add("Card");
    if (paymentController.upi) availableMethods.add("UPI");
    if (paymentController.credit) availableMethods.add("Credit");

    if (availableMethods.isNotEmpty) selectedMethod = availableMethods.first;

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
                constraints: const BoxConstraints(
                  maxWidth: 420,
                  maxHeight: 650,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryBlueColor,
                            AppColors.primaryBlueColor.withOpacity(0.85),
                          ],
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.call_split_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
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
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "\u20b9${paidAmount.toStringAsFixed(0)} paid",
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                "\u20b9${totalAmount.toStringAsFixed(0)} total",
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0),
                              backgroundColor: Colors.white.withOpacity(0.3),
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
                    ),
                    // Content
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Remaining card
                            Container(
                              padding: const EdgeInsets.all(16),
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
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: remainingAmount > 0
                                      ? Colors.orange.shade200
                                      : Colors.green.shade200,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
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
                                  const SizedBox(width: 14),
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
                                        const SizedBox(height: 2),
                                        Text(
                                          "\u20b9${remainingAmount.abs().toStringAsFixed(2)}",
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
                            const SizedBox(height: 20),

                            if (remainingAmount > 0 &&
                                availableMethods.isNotEmpty) ...[
                              const Text(
                                "Add Payment",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: availableMethods.map((method) {
                                  final isMethodSelected =
                                      selectedMethod == method;
                                  return GestureDetector(
                                    onTap: () => setDialogState(() {
                                      selectedMethod = method;
                                      creditError = null;
                                    }),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: isMethodSelected
                                            ? LinearGradient(
                                                colors: [
                                                  AppColors.primaryBlueColor,
                                                  AppColors.primaryBlueColor
                                                      .withOpacity(0.8),
                                                ],
                                              )
                                            : null,
                                        color: isMethodSelected
                                            ? null
                                            : Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _getPaymentIcon(method),
                                            size: 18,
                                            color: isMethodSelected
                                                ? Colors.white
                                                : Colors.grey.shade600,
                                          ),
                                          const SizedBox(width: 8),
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
                              const SizedBox(height: 16),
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
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        decoration: InputDecoration(
                                          prefixText: '\u20b9 ',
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
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 14,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  GestureDetector(
                                    onTap: () {
                                      final amount = double.tryParse(
                                        amountController.text,
                                      );
                                      if (amount != null && amount > 0) {
                                        if (selectedMethod == "Credit" &&
                                            (saleCtrl.customerId == null ||
                                                saleCtrl.isWalkIn)) {
                                          setDialogState(() {
                                            creditError =
                                                'Credit requires a customer';
                                          });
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
                                            totalAmount + 1)
                                          return;
                                        setDialogState(() {
                                          tempPayments.add({
                                            'paymentMethod': selectedMethod,
                                            'amount': amount,
                                          });
                                          amountController.clear();
                                          creditError = null;
                                        });
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppColors.primaryBlueColor,
                                            AppColors.primaryBlueColor
                                                .withOpacity(0.8),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: const Icon(
                                        Icons.add_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (creditError != null) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.red.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        color: Colors.red.shade700,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          creditError!,
                                          style: TextStyle(
                                            color: Colors.red.shade700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _splitQuickButton(
                                      "Remaining",
                                      remainingAmount,
                                      amountController,
                                      setDialogState,
                                    ),
                                    const SizedBox(width: 8),
                                    _splitQuickButton(
                                      "Half",
                                      remainingAmount / 2,
                                      amountController,
                                      setDialogState,
                                    ),
                                    const SizedBox(width: 8),
                                    _splitQuickButton(
                                      "\u20b9500",
                                      500,
                                      amountController,
                                      setDialogState,
                                    ),
                                    const SizedBox(width: 8),
                                    _splitQuickButton(
                                      "\u20b91000",
                                      1000,
                                      amountController,
                                      setDialogState,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],

                            if (tempPayments.isNotEmpty) ...[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "Payment Breakdown",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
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
                              const SizedBox(height: 12),
                              ...tempPayments.asMap().entries.map((entry) {
                                final index = entry.key;
                                final payment = entry.value;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.grey.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _getPaymentIcon(
                                          payment['paymentMethod'],
                                        ),
                                        size: 20,
                                        color: AppColors.primaryBlueColor,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Text(
                                          payment['paymentMethod'],
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primaryTextColor,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        "\u20b9${payment['amount'].toStringAsFixed(0)}",
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryBlueColor,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      GestureDetector(
                                        onTap: () => setDialogState(() {
                                          tempPayments.removeAt(index);
                                        }),
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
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
                              }),
                            ] else ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 30,
                                ),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(16),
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
                                      const SizedBox(height: 14),
                                      Text(
                                        "No payments added yet",
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.grey.shade500,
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
                    // Bottom buttons
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: const BorderRadius.only(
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
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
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
                          const SizedBox(width: 12),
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
                                          saleCtrl.setSplitPayments(
                                            List.from(tempPayments),
                                          );
                                          Navigator.pop(context);
                                        }
                                      : null,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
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
                                          const SizedBox(width: 8),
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

  Widget _splitQuickButton(
    String label,
    double amount,
    TextEditingController controller,
    StateSetter setDialogState,
  ) {
    return GestureDetector(
      onTap: () => setDialogState(() {
        controller.text = amount.toStringAsFixed(2);
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

  // ── Helpers ─────────────────────────────────────────────────────────────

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

  String _getCartItemName(LocalCartItem cartItem) {
    String name = cartItem.item.itemName ?? 'Unknown';
    if (cartItem.variantId != null && cartItem.item.variants != null) {
      final variant = cartItem.item.variants!
          .where((v) => v.id == cartItem.variantId)
          .toList();
      if (variant.isNotEmpty && variant.first.name != null) {
        name = '$name (${variant.first.name})';
      }
    }
    return name;
  }
}
