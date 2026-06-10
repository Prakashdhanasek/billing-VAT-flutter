import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_customers_request_model.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/kot_screens/kot_screen.dart';
import 'package:accounting_flutter/views/kot_screens/model/kot_printer_list_response_model.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetBranchDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../utils/app_colors.dart';
import '../../../utils/app_text.dart';
import '../../../utils/app_text_styles.dart';

/// Right-side cart panel for tablet landscape KOT view.
/// Shows cart items, customer, payment (Quick Bill), and Generate KOT / Quick Bill button.
class KotTabletCartPanel extends StatefulWidget {
  const KotTabletCartPanel({super.key});

  @override
  State<KotTabletCartPanel> createState() => _KotTabletCartPanelState();
}

class _KotTabletCartPanelState extends State<KotTabletCartPanel> {
  final TextEditingController _cashReceivedController = TextEditingController();
  final TextEditingController _walkInNameController = TextEditingController();
  bool _initialized = false;

  // Customer state
  int? _selectedCustomerId;
  bool _isWalkIn = true;

  // Printer state
  late ThermalPrintService _thermalPrintService;
  List<KotPrinterListResponseModel> _apiPrinters = [];
  bool _isLoadingPrinters = true;
  bool _kotBluetoothEnabled = false;
  bool _kotIs80mm = true;
  final List<String> _printerErrors = [];
  final List<String> _printerSuccesses = [];
  final List<KotPrinterListResponseModel> _failedApiPrinters = [];

  // Track which cart items are expanded to show discount/note
  final Set<int> _expandedCartItems = {};

  @override
  void initState() {
    super.initState();
    _thermalPrintService = ThermalPrintService();
    _loadKotPrinters();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _initPanel();
      });
    }
  }

  void _initPanel() {
    final customerController =
        Provider.of<CustomerController>(context, listen: false);
    if (customerController.allCustomers.isEmpty) {
      customerController.getCustomers(context: context);
    }

    final kotController =
        Provider.of<KotController>(context, listen: false);
    kotController.fetchPermissions(context: context);
    Provider.of<GeneralSettingsController>(context, listen: false)
        .fetchGeneralSettings(context: context);

    if (!kotController.isTableRequired) {
      final paymentController =
          Provider.of<PaymentServicesController>(context, listen: false);
      paymentController
          .fetchPaymentServices(
            context: context,
            branchId: kotController.selectedBranchId,
          )
          .then((_) {
        final isDelivery = (kotController.selectedOrderType?.name
                    ?.toLowerCase()
                    .contains('delivery') ??
                false);
        if (isDelivery) {
          kotController.setSelectedPaymentMethod("Cash on Delivery");
        } else if (paymentController.cash) {
          kotController.setSelectedPaymentMethod("Cash");
        } else if (paymentController.card) {
          kotController.setSelectedPaymentMethod("Card");
        } else if (paymentController.upi) {
          kotController.setSelectedPaymentMethod("UPI");
        } else if (paymentController.credit &&
            _selectedCustomerId != null) {
          kotController.setSelectedPaymentMethod("Credit");
        } else if (paymentController.split) {
          kotController.setSelectedPaymentMethod("Split Payment");
        }
      });
    }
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
      }
    } catch (e) {
      log('Error loading KOT printers: $e');
      if (mounted) setState(() => _isLoadingPrinters = false);
    }
  }

  @override
  void dispose() {
    _cashReceivedController.dispose();
    _walkInNameController.dispose();
    super.dispose();
  }

  void _updateControllerCustomer() {
    final kotController =
        Provider.of<KotController>(context, listen: false);
    if (_isWalkIn) {
      kotController.setWalkIn();
    } else {
      kotController.setSelectedCustomer(_selectedCustomerId);
    }
  }

  // ==================== BUILD ====================

  @override
  Widget build(BuildContext context) {
    return Consumer<KotController>(
      builder: (context, controller, child) {
        final subtotal = controller.subtotalAmount;
        final taxAmount = controller.totalTax;
        final total = controller.totalAmount;
        final discount = controller.totalDiscount;
        final isQuickBill = !controller.isTableRequired;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              left: BorderSide(color: Colors.grey.shade200, width: 1),
            ),
          ),
          child: Column(
            children: [
              // Header
              _buildHeader(controller, isQuickBill),

              // Scrollable content
              Expanded(
                child: controller.cart.isEmpty
                    ? _buildEmptyCart()
                    : SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Column(
                          children: [
                            // Customer Section
                            _buildCustomerSection(),
                            const SizedBox(height: 10),

                            // Cart Items
                            _buildCartItemsList(controller),
                            const SizedBox(height: 10),

                            // Tax Type (Quick Bill only)
                            if (isQuickBill) ...[
                              _buildTaxTypeSection(controller),
                              const SizedBox(height: 10),
                            ],

                            // Payment Methods (Quick Bill only)
                            if (isQuickBill) ...[
                              _buildPaymentMethodsSection(
                                  controller, total),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ),
                      ),
              ),

              // Bottom section with summary + generate button
              _buildBottomSection(
                  controller, subtotal, taxAmount, total, discount),
            ],
          ),
        );
      },
    );
  }

  // ==================== HEADER ====================

  Widget _buildHeader(KotController controller, bool isQuickBill) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            isQuickBill
                ? Icons.receipt_rounded
                : Icons.receipt_long_rounded,
            size: 20,
            color: AppColors.primaryBlueColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: isQuickBill ? "Quick Bill" : "KOT Cart",
                  style: appTextStyle(
                      14, FontWeight.w700, AppColors.primaryTextColor),
                ),
                if (controller.selectedOrderType != null)
                  AppText(
                    text: controller.selectedOrderType!.name ?? '',
                    style: appTextStyle(
                        11, FontWeight.w500, AppColors.mediumGrey),
                  ),
              ],
            ),
          ),
          // Table badge (if applicable)
          if (controller.isTableRequired &&
              controller.selectedTable != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.grid_view_rounded,
                      size: 14, color: AppColors.primaryBlueColor),
                  const SizedBox(width: 4),
                  AppText(
                    text: controller.selectedTableName ??
                        controller.selectedTable ??
                        '',
                    style: appTextStyle(
                        11, FontWeight.w600, AppColors.primaryBlueColor),
                  ),
                ],
              ),
            ),
          // Item count badge
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: AppText(
              text: "${controller.totalItems}",
              style:
                  appTextStyle(12, FontWeight.w700, AppColors.whiteColor),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== EMPTY CART ====================

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined,
              size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          AppText(
            text: "Add items to cart",
            style:
                appTextStyle(14, FontWeight.w500, AppColors.hintTextColor),
          ),
          const SizedBox(height: 4),
          AppText(
            text: "Tap items from the menu to add",
            style:
                appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  // ==================== CART ITEMS (EXPANDABLE) ====================

  Widget _buildCartItemsList(KotController controller) {
    final cartEntries = controller.cart.entries.toList();
    final canDiscount = controller.canManageDiscount();

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: cartEntries.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade200),
      itemBuilder: (context, index) {
        final entry = cartEntries[index];
        return _buildCartItemRow(controller, entry.key, entry.value, index + 1, canDiscount);
      },
    );
  }

  Widget _buildCartItemRow(
    KotController controller,
    int cartId,
    KotCartItem cartItem,
    int index,
    bool canDiscount,
  ) {
    final isExpanded = _expandedCartItems.contains(cartId);
    final itemName = cartItem.displayName.capitalizeFirst();
    final quantity = cartItem.quantity;
    final totalPrice = cartItem.totalPrice;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          // Main row - tappable to expand
          GestureDetector(
            onTap: () {
              setState(() {
                if (_expandedCartItems.contains(cartId)) {
                  _expandedCartItems.remove(cartId);
                } else {
                  _expandedCartItems.clear();
                  _expandedCartItems.add(cartId);
                }
              });
            },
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
                      style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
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
                                text: itemName,
                                style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                              size: 16,
                              color: AppColors.mediumGrey,
                            ),
                          ],
                        ),
                        // Show compact info when collapsed
                        if (!isExpanded && cartItem.note.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              children: [
                                Flexible(
                                  child: AppText(
                                    text: 'Note: ${cartItem.note}',
                                    style: appTextStyle(10, FontWeight.w500, AppColors.primaryBlueColor),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  _cartQtyButton(Icons.remove, () => controller.removeFromCart(cartId)),
                  Container(
                    constraints: const BoxConstraints(minWidth: 28),
                    alignment: Alignment.center,
                    child: GestureDetector(
                      onTap: () => _showCartQuantityDialog(controller, cartId, cartItem, quantity),
                      child: AppText(
                        text: quantity % 1 == 0 ? quantity.toInt().toString() : quantity.toStringAsFixed(1),
                        style: appTextStyle(13, FontWeight.w700, AppColors.primaryTextColor),
                      ),
                    ),
                  ),
                  _cartQtyButton(Icons.add, () {
                    if (cartItem.variant != null) {
                      controller.addVariantToCart(cartItem.item, cartItem.variant!);
                    } else {
                      controller.addToCart(cartItem.item);
                    }
                  }),
                  const SizedBox(width: 8),
                  AppText(
                    text: '\u20b9${totalPrice.toStringAsFixed(2)}',
                    style: appTextStyle(13, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  GestureDetector(
                    onTap: () {
                      controller.setItemQuantity(cartId, 0);
                      _expandedCartItems.remove(cartId);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(Icons.close, size: 16, color: AppColors.redColor),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Expandable section: Note
          if (isExpanded)
            _buildExpandedCartFields(controller, cartId, cartItem, canDiscount),
        ],
      ),
    );
  }

  Widget _buildExpandedCartFields(
    KotController controller,
    int cartId,
    KotCartItem cartItem,
    bool canDiscount,
  ) {
    return Container(
      margin: const EdgeInsets.only(left: 22, top: 4, bottom: 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          // Rate display
          Row(
            children: [
              AppText(
                text: 'Rate:',
                style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
              ),
              const SizedBox(width: 8),
              AppText(
                text: '\u20b9${cartItem.unitPrice.toStringAsFixed(2)}',
                style: appTextStyle(11, FontWeight.w600, AppColors.primaryBlueColor),
              ),
              if (cartItem.quantity > 1) ...[
                AppText(
                  text: ' × ${cartItem.quantity % 1 == 0 ? cartItem.quantity.toInt() : cartItem.quantity.toStringAsFixed(2)}',
                  style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                ),
              ],
            ],
          ),

          const SizedBox(height: 8),
          // Note field
          Row(
            children: [
              AppText(
                text: 'Note:',
                style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 30,
                  child: TextFormField(
                    key: ValueKey('kot_note_$cartId'),
                    initialValue: cartItem.note,
                    decoration: InputDecoration(
                      hintText: 'Add note...',
                      hintStyle: appTextStyle(10, FontWeight.w400, AppColors.hintTextColor),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
                        borderSide: BorderSide(color: AppColors.primaryBlueColor),
                      ),
                    ),
                    style: appTextStyle(11, FontWeight.w500, AppColors.primaryTextColor),
                    onChanged: (value) {
                      controller.updateItemNote(cartId, value);
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cartQtyButton(IconData icon, VoidCallback onTap) {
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

  void _showCartQuantityDialog(
    KotController controller,
    int cartId,
    KotCartItem cartItem,
    double currentQuantity,
  ) {
    final qtyController = TextEditingController(
      text: currentQuantity % 1 == 0
          ? currentQuantity.toInt().toString()
          : currentQuantity.toString(),
    );

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: AppText(
          text: "Enter Quantity",
          style: appTextStyle(16, FontWeight.w700, AppColors.primaryTextColor),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: cartItem.displayName,
              style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qtyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: InputDecoration(
                labelText: 'Quantity',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
                ),
              ),
              onSubmitted: (value) {
                final qty = double.tryParse(value);
                if (qty != null && qty > 0) {
                  controller.setItemQuantity(cartId, qty);
                } else if (qty == 0) {
                  controller.setItemQuantity(cartId, 0);
                  _expandedCartItems.remove(cartId);
                }
                Navigator.pop(dialogContext);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: AppText(text: "Cancel", style: appTextStyle(13, FontWeight.w600, AppColors.mediumGrey)),
          ),
          ElevatedButton(
            onPressed: () {
              final qty = double.tryParse(qtyController.text);
              if (qty != null && qty > 0) {
                controller.setItemQuantity(cartId, qty);
              } else if (qty == 0) {
                controller.setItemQuantity(cartId, 0);
                _expandedCartItems.remove(cartId);
              }
              Navigator.pop(dialogContext);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: AppText(text: "Update", style: appTextStyle(13, FontWeight.w700, Colors.white)),
          ),
        ],
      ),
    );
  }

  // ==================== CUSTOMER SECTION ====================

  Widget _buildCustomerSection() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: AppColors.mediumGrey.withAlpha(20),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person_outline_rounded,
                  size: 16, color: AppColors.primaryBlueColor),
              const SizedBox(width: 6),
              AppText(
                text: 'Customer',
                style: appTextStyle(
                    12, FontWeight.w600, AppColors.primaryTextColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildCustomerDropdown()),
              const SizedBox(width: 6),
              _buildQuickAddButton(),
              const SizedBox(width: 6),
              _buildWalkInWidget(),
            ],
          ),
          if (_isWalkIn) ...[
            const SizedBox(height: 8),
            _buildWalkInNameField(),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomerDropdown() {
    return Consumer<CustomerController>(
      builder: (context, controller, child) {
        final customers = controller.allCustomers;
        return Autocomplete<Object>(
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (textEditingValue.text.isEmpty) return customers;
            return customers.where((customer) {
              return ((customer as dynamic).name ?? '')
                  .toLowerCase()
                  .contains(textEditingValue.text.toLowerCase());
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
              final selectedCustomer = customers.any(
                      (c) => (c as dynamic).id == _selectedCustomerId)
                  ? customers.firstWhere(
                      (c) => (c as dynamic).id == _selectedCustomerId)
                  : null;
              if (selectedCustomer != null) {
                textEditingController.text =
                    (selectedCustomer as dynamic).name ?? '';
              }
            }
            return Container(
              height: 36,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: textEditingController,
                focusNode: focusNode,
                onChanged: (value) {
                  if (value.isNotEmpty && _isWalkIn) {
                    setState(() => _isWalkIn = false);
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
                    12, FontWeight.w500, AppColors.primaryTextColor),
                decoration: InputDecoration(
                  hintText: 'Search Customer',
                  hintStyle: appTextStyle(
                      12, FontWeight.w500, AppColors.mediumGrey),
                  prefixIcon: Icon(Icons.search,
                      size: 18, color: AppColors.mediumGrey),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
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
                  constraints: const BoxConstraints(maxHeight: 200),
                  width: 280,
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
                            style: appTextStyle(12, FontWeight.w500,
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

  Widget _buildQuickAddButton() {
    return GestureDetector(
      onTap: _showQuickAddCustomerDialog,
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: _isWalkIn
              ? AppColors.primaryBlueColor
              : AppColors.lightGrey,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primaryBlueColor, width: 1),
        ),
        child: AppText(
          text: "Walk In",
          style: appTextStyle(
            12,
            FontWeight.w500,
            _isWalkIn
                ? AppColors.whiteColor
                : AppColors.primaryBlueColor,
          ),
        ),
      ),
    );
  }

  Widget _buildWalkInNameField() {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextField(
        controller: _walkInNameController,
        textCapitalization: TextCapitalization.words,
        style:
            appTextStyle(12, FontWeight.w500, AppColors.primaryTextColor),
        decoration: InputDecoration(
          hintText: 'Enter customer name (optional)',
          hintStyle:
              appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
          prefixIcon: Icon(Icons.person_outline,
              size: 18, color: AppColors.mediumGrey),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                color: AppColors.primaryBlueColor, width: 1.5),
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
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.person_add_rounded,
                    color: AppColors.primaryBlueColor, size: 24),
              ),
              const SizedBox(width: 12),
              AppText(
                text: "Quick Add Customer",
                style: appTextStyle(
                    18, FontWeight.w700, AppColors.primaryTextColor),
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
                  style: appTextStyle(
                      14, FontWeight.w600, AppColors.primaryTextColor),
                  decoration: InputDecoration(
                    labelText: 'Customer Name *',
                    hintText: 'Enter customer name',
                    prefixIcon: Icon(Icons.person_outline,
                        size: 20, color: AppColors.mediumGrey),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter customer name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: mobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  style: appTextStyle(
                      14, FontWeight.w600, AppColors.primaryTextColor),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly
                  ],
                  decoration: InputDecoration(
                    labelText: 'Mobile Number *',
                    hintText: 'Enter 10-digit mobile number',
                    prefixIcon: Icon(Icons.phone_outlined,
                        size: 20, color: AppColors.mediumGrey),
                    counterText: '',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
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
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppText(
                text: "Cancel",
                style:
                    appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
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
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: AppText(
                text: "Add Customer",
                style: appTextStyle(
                    14, FontWeight.w700, AppColors.whiteColor),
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
    final customerController =
        Provider.of<CustomerController>(context, listen: false);
    final kotController =
        Provider.of<KotController>(context, listen: false);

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
        return customer.mobileNumber == mobileNumber &&
            customer.name == name;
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.receipt_long_rounded,
              size: 18, color: AppColors.primaryBlueColor),
          const SizedBox(width: 8),
          Text('Tax:',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryTextColor)),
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
                _buildTaxChip('GST', controller),
                _buildTaxChip('IGST', controller),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaxChip(String type, KotController controller) {
    final isSelected = controller.taxType == type;
    return GestureDetector(
      onTap: () => controller.setTaxType(type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlueColor
              : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          type,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  // ==================== PAYMENT METHODS ====================

  Widget _buildPaymentMethodsSection(
      KotController controller, double total) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.payment_rounded,
                  size: 18, color: Colors.green.shade600),
              const SizedBox(width: 8),
              AppText(
                text: 'Payment',
                style: appTextStyle(
                    13, FontWeight.w600, AppColors.primaryTextColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Consumer<PaymentServicesController>(
            builder: (context, paymentController, child) {
              final paymentMethod = controller.selectedPaymentMethod;
              return Column(
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (controller.selectedOrderType?.name
                              ?.toLowerCase()
                              .contains('delivery') ??
                          false)
                        _buildPaymentChip(
                          title: "COD",
                          icon: Icons.delivery_dining_rounded,
                          isSelected:
                              paymentMethod == "Cash on Delivery",
                          onTap: () => controller
                              .setSelectedPaymentMethod(
                                  "Cash on Delivery"),
                        ),
                      if (paymentController.cash)
                        _buildPaymentChip(
                          title: "Cash",
                          icon: Icons.money_rounded,
                          isSelected: paymentMethod == "Cash",
                          onTap: () => controller
                              .setSelectedPaymentMethod("Cash"),
                        ),
                      if (paymentController.card)
                        _buildPaymentChip(
                          title: "Card",
                          icon: Icons.credit_card_rounded,
                          isSelected: paymentMethod == "Card",
                          onTap: () => controller
                              .setSelectedPaymentMethod("Card"),
                        ),
                      if (paymentController.upi)
                        _buildPaymentChip(
                          title: "UPI",
                          icon: Icons.qr_code_rounded,
                          isSelected: paymentMethod == "UPI",
                          onTap: () => controller
                              .setSelectedPaymentMethod("UPI"),
                        ),
                      if (paymentController.credit)
                        _buildPaymentChip(
                          title: "Credit",
                          icon:
                              Icons.account_balance_wallet_rounded,
                          isSelected: paymentMethod == "Credit",
                          onTap: () {
                            if (_isWalkIn ||
                                _selectedCustomerId == null) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: const Text(
                                      'Credit requires a customer'),
                                  backgroundColor: Colors.red,
                                  behavior:
                                      SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }
                            controller.setSelectedPaymentMethod(
                                "Credit");
                          },
                        ),
                      if (paymentController.split)
                        _buildPaymentChip(
                          title: "Split",
                          icon: Icons.call_split_rounded,
                          isSelected:
                              paymentMethod == "Split Payment",
                          onTap: () {
                            controller.setSelectedPaymentMethod(
                                "Split Payment");
                            _showSplitPaymentDialog(
                                total, controller);
                          },
                        ),
                    ],
                  ),

                  // Cash received section
                  if (paymentMethod == "Cash") ...[
                    Consumer<GeneralSettingsController>(
                      builder:
                          (context, gsController, child) {
                        final branchId =
                            controller.selectedBranchId;
                        final settings = gsController
                                .getGeneralSettings.isNotEmpty
                            ? gsController.getGeneralSettings
                                .firstWhere(
                                (s) => s.branchId == branchId,
                                orElse: () => gsController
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
                              const SizedBox(height: 10),
                              _buildCashReceivedSection(
                                total,
                                controller,
                                showCashReceived:
                                    showCashReceived,
                                showCashBalance:
                                    showCashBalance,
                              ),
                            ],
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],

                  // Split payment summary
                  if (paymentMethod == "Split Payment" &&
                      controller.splitPayments.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildSplitPaymentSummary(
                        total, controller),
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
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(colors: [
                  AppColors.primaryBlueColor,
                  AppColors.primaryBlueColor.withOpacity(0.8),
                ])
              : null,
          color: isSelected ? null : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlueColor
                        .withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 16,
                color: isSelected
                    ? Colors.white
                    : Colors.grey.shade600),
            const SizedBox(width: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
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
  }

  // ==================== CASH RECEIVED ====================

  Widget _buildCashReceivedSection(
    double total,
    KotController controller, {
    bool showCashReceived = true,
    bool showCashBalance = true,
  }) {
    final balance = controller.cashReceived - total;
    final hasInput = controller.hasCashInput;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: AppColors.primaryBlueColor.withOpacity(0.3)),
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
                    12, FontWeight.w600, AppColors.primaryTextColor),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: AppText(
                  text: "Total: ₹${total.toStringAsFixed(2)}",
                  style: appTextStyle(
                      10, FontWeight.w600, AppColors.primaryBlueColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (showCashReceived)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "Cash Received",
                        style: appTextStyle(
                            10, FontWeight.w500, AppColors.hintTextColor),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _cashReceivedController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                                decimal: true),
                        style: appTextStyle(13, FontWeight.w600,
                            AppColors.primaryTextColor),
                        decoration: InputDecoration(
                          prefixText: '₹ ',
                          hintText: '0.00',
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                                color: Colors.grey.shade300),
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
              if (showCashReceived && showCashBalance)
                const SizedBox(width: 8),
              if (showCashBalance)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "Balance",
                        style: appTextStyle(
                            10, FontWeight.w500, AppColors.hintTextColor),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 10),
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
                            13,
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
                children: controller
                    .getQuickAmountSuggestions(overrideTotal: total)
                    .map((suggestion) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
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
      double amount, String label, KotController controller) {
    final isSelected = controller.cashReceived == amount;
    return GestureDetector(
      onTap: () {
        controller.setCashReceived(amount);
        _cashReceivedController.text = amount.toStringAsFixed(0);
      },
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlueColor
              : AppColors.whiteColor,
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
            isSelected
                ? AppColors.whiteColor
                : AppColors.primaryTextColor,
          ),
        ),
      ),
    );
  }

  // ==================== SPLIT PAYMENT ====================

  Widget _buildSplitPaymentSummary(
      double total, KotController controller) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: AppColors.primaryBlueColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.call_split_rounded,
                      size: 16, color: AppColors.primaryBlueColor),
                  const SizedBox(width: 6),
                  Text("Split Breakdown",
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryTextColor)),
                ],
              ),
              GestureDetector(
                onTap: () =>
                    _showSplitPaymentDialog(total, controller),
                child: Icon(Icons.edit_rounded,
                    size: 16, color: AppColors.primaryBlueColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...controller.splitPayments
              .asMap()
              .entries
              .map((entry) {
            final payment = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(_getPaymentIcon(payment['paymentMethod']),
                      size: 14, color: AppColors.primaryBlueColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(payment['paymentMethod'],
                        style: const TextStyle(fontSize: 12)),
                  ),
                  Text(
                      "₹${(payment['amount'] as num).toStringAsFixed(0)}",
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryBlueColor)),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () =>
                        controller.removeSplitPayment(entry.key),
                    child: Icon(Icons.close_rounded,
                        size: 16, color: Colors.red.shade400),
                  ),
                ],
              ),
            );
          }),
        ],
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

  void _showSplitPaymentDialog(
      double totalAmount, KotController kotController) {
    final amountController = TextEditingController();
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
    if (paymentController.credit && hasCustomer) {
      availableMethods.add("Credit");
    }
    if (availableMethods.isNotEmpty) {
      selectedMethod = availableMethods.first;
    }

    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final paidAmount = tempPayments.fold(
                0.0,
                (sum, p) =>
                    sum + (p['amount'] as num).toDouble());
            final remainingAmount = totalAmount - paidAmount;

            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.call_split_rounded,
                            size: 20,
                            color: AppColors.primaryBlueColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text("Split Payment",
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700)),
                              Text(
                                  "Total: ₹${totalAmount.toStringAsFixed(2)}  Remaining: ₹${remainingAmount.toStringAsFixed(2)}",
                                  style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          AppColors.mediumGrey)),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Icon(Icons.close,
                              color: AppColors.mediumGrey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Payment method chips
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
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isMethodSelected
                                  ? AppColors.primaryBlueColor
                                  : Colors.grey.shade100,
                              borderRadius:
                                  BorderRadius.circular(10),
                            ),
                            child: Text(method,
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isMethodSelected
                                        ? Colors.white
                                        : Colors.grey.shade700)),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                              decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        prefixText: '₹ ',
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 14),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final amount = double.tryParse(
                                  amountController.text) ??
                              0.0;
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
                          backgroundColor:
                              AppColors.primaryBlueColor,
                          padding: const EdgeInsets.symmetric(
                              vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10)),
                        ),
                        child: const Text("Add Payment",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (tempPayments.isNotEmpty)
                      Container(
                        constraints:
                            const BoxConstraints(maxHeight: 150),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: tempPayments.length,
                          itemBuilder: (context, index) {
                            final payment = tempPayments[index];
                            return Container(
                              margin:
                                  const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius:
                                    BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                      child: Text(
                                          payment[
                                              'paymentMethod'],
                                          style: const TextStyle(
                                              fontSize: 13))),
                                  Text(
                                      "₹${(payment['amount'] as num).toStringAsFixed(0)}",
                                      style: TextStyle(
                                          fontWeight:
                                              FontWeight.w700,
                                          color: AppColors
                                              .primaryBlueColor)),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => setDialogState(
                                        () => tempPayments
                                            .removeAt(index)),
                                    child: Icon(Icons.close,
                                        size: 18,
                                        color: Colors
                                            .red.shade400),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),

                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          kotController
                              .setSplitPayments(tempPayments);
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: AppColors.primaryBlueColor,
                              width: 1.5),
                          padding: const EdgeInsets.symmetric(
                              vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10)),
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

  // ==================== BOTTOM SECTION ====================

  Widget _buildBottomSection(
    KotController controller,
    double subtotal,
    double taxAmount,
    double total,
    double discount,
  ) {
    final isQuickBill = !controller.isTableRequired;

    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            offset: const Offset(0, -2),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Summary row
          Row(
            children: [
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _summaryItem("Sub", subtotal),
                      if (discount > 0) ...[
                        _summaryDivider(),
                        _summaryItem("Disc", discount,
                            color: Colors.green[700]!, prefix: "-"),
                      ],
                      _summaryDivider(),
                      _summaryItem("Tax", taxAmount),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AppText(
                text: "₹${total.toStringAsFixed(2)}",
                style: appTextStyle(
                    16, FontWeight.w800, AppColors.primaryTextColor),
              ),
            ],
          ),

          const SizedBox(height: 10),
          Divider(
              color: AppColors.hintTextColor.withOpacity(0.6),
              thickness: 1),
          const SizedBox(height: 8),

          // Generate button
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () => _onSubmit(controller),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isQuickBill
                      ? Colors.green.shade600
                      : AppColors.primaryBlueColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isQuickBill
                            ? Icons.receipt_rounded
                            : Icons.receipt_long_rounded,
                        size: 18,
                        color: AppColors.whiteColor,
                      ),
                      const SizedBox(height: 2),
                      AppText(
                        text: isQuickBill
                            ? "Quick Bill"
                            : "Generate KOT",
                        style: appTextStyle(
                            12, FontWeight.w600, AppColors.whiteColor),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, double value,
      {Color? color, String prefix = ""}) {
    final c = color ?? AppColors.primaryTextColor;
    return Row(
      children: [
        AppText(
          text: "$label:",
          style: appTextStyle(11, FontWeight.w600, c),
        ),
        const SizedBox(width: 3),
        AppText(
          text: "$prefix₹${value.toStringAsFixed(2)}",
          style: appTextStyle(11, FontWeight.w700, c),
        ),
      ],
    );
  }

  Widget _summaryDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: SizedBox(
        height: 14,
        child: VerticalDivider(
            color: AppColors.hintTextColor, thickness: 1),
      ),
    );
  }

  // ==================== SUBMIT LOGIC ====================

  void _onSubmit(KotController controller) {
    if (controller.totalItems == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one item'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (controller.isTableRequired &&
        controller.selectedTable == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a table for Dine In orders'),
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
  }

  Future<void> _onGenerateKot(KotController controller) async {
    if (_isLoadingPrinters) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Printer settings still loading, please wait...')),
      );
      return;
    }

    String? customerName;
    if (_isWalkIn) {
      final walkInName = _walkInNameController.text.trim();
      customerName = walkInName.isNotEmpty ? walkInName : null;
    } else if (_selectedCustomerId != null) {
      final customerController =
          Provider.of<CustomerController>(context, listen: false);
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
      final kotNo = response['kotNo'] as String?;
      if (kotNo != null) {
        final kotDetails = await controller.fetchKotByKotNo(
          context: context,
          kotNo: kotNo,
        );

        if (kotDetails != null && mounted) {
          final tName = controller.selectedTableName;
          if (tName != null) kotDetails['tableName'] = tName;

          final gsController =
              Provider.of<GeneralSettingsController>(context,
                  listen: false);
          final gsSettings = gsController.getGeneralSettings;
          final branchId = controller.selectedBranchId;
          bool shouldSendKotToKitchen = false;

          if (gsSettings.isNotEmpty) {
            final branchSettings = gsSettings.firstWhere(
              (s) => s.branchId == branchId,
              orElse: () => gsSettings.first,
            );
            shouldSendKotToKitchen =
                branchSettings.sendKotToKitchen ?? false;
          }

          if (shouldSendKotToKitchen) {
            try {
              await _printKotReceipt(kotDetails);
            } catch (e) {
              log('Error in KOT print flow: $e');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'KOT generated but print failed: $e'),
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
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const KotScreen()),
          (route) => route.isFirst,
        );
      }
    }
  }

  Future<void> _onQuickBill(KotController controller) async {
    // Validate payment method
    if (controller.selectedPaymentMethod.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a payment method'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (controller.selectedPaymentMethod == 'Credit' &&
        (_isWalkIn || _selectedCustomerId == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Credit requires a customer'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (controller.selectedPaymentMethod == 'Split Payment' &&
        controller.splitPayments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add split payment details'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Cash validation
    if (controller.selectedPaymentMethod == 'Cash') {
      final gsController = Provider.of<GeneralSettingsController>(
          context,
          listen: false);
      final branchId = controller.selectedBranchId;
      final settings = gsController.getGeneralSettings.isNotEmpty
          ? gsController.getGeneralSettings.firstWhere(
              (s) => s.branchId == branchId,
              orElse: () => gsController.getGeneralSettings.first)
          : null;
      final showCashReceived = settings?.showCashReceived ?? false;

      if (showCashReceived && controller.cashReceived <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter cash received amount'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (showCashReceived &&
          controller.cashReceived < controller.totalAmount) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Cash received is less than total amount'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    String? customerName;
    if (_isWalkIn) {
      final walkInName = _walkInNameController.text.trim();
      customerName = walkInName.isNotEmpty ? walkInName : null;
    } else if (_selectedCustomerId != null) {
      final customerController =
          Provider.of<CustomerController>(context, listen: false);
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
      final billNo = response['billNo'] as String? ??
          response['invoiceNumber'] as String?;
      final billCreatedAt = response['createdAt'] as String?;

      if (kotNo != null) {
        final kotDetails = await controller.fetchKotByKotNo(
          context: context,
          kotNo: kotNo,
        );

        if (kotDetails != null && mounted) {
          final tName = controller.selectedTableName;
          if (tName != null) kotDetails['tableName'] = tName;

          final gsController =
              Provider.of<GeneralSettingsController>(context,
                  listen: false);
          final gsSettings = gsController.getGeneralSettings;
          final branchId = controller.selectedBranchId;
          bool shouldSendKotToKitchen = false;
          bool shouldSendCashReceipt = true;

          if (gsSettings.isNotEmpty) {
            final branchSettings = gsSettings.firstWhere(
              (s) => s.branchId == branchId,
              orElse: () => gsSettings.first,
            );
            shouldSendKotToKitchen =
                branchSettings.sendKotToKitchen ?? false;
            shouldSendCashReceipt =
                branchSettings.sendCashReceipt ?? true;
          }

          if (shouldSendKotToKitchen) {
            try {
              await _printKotReceipt(kotDetails);
            } catch (e) {
              log('Error in Quick Bill KOT print: $e');
            }
          }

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
              log('Error in Quick Bill cash receipt: $e');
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

  // ==================== PRINTING ====================

  Future<void> _printKotReceipt(
      Map<String, dynamic> kotDetails) async {
    final hasIpPrinters = _apiPrinters.isNotEmpty;
    final hasBluetooth = _kotBluetoothEnabled;

    if (!hasIpPrinters && !hasBluetooth) {
      log('KOT Print: No printers configured');
      return;
    }

    _printerErrors.clear();
    _printerSuccesses.clear();
    _failedApiPrinters.clear();

    List<Map<String, dynamic>> allItems = [];
    if (kotDetails['items'] is List) {
      allItems =
          (kotDetails['items'] as List).cast<Map<String, dynamic>>();
    }

    bool isPrinting = true;
    bool btFailed = false;
    bool printStarted = false;

    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (isPrinting && !printStarted) {
            printStarted = true;
            Future.microtask(() async {
              int kotPrintCount = 1;
              try {
                final gsController =
                    context.read<GeneralSettingsController>();
                await gsController.fetchGeneralSettings(
                    context: context);
                final gsSettings = gsController.getGeneralSettings;
                final branchId =
                    context.read<KotController>().selectedBranchId;
                if (gsSettings.isNotEmpty) {
                  final branchSettings = branchId != null
                      ? gsSettings.firstWhere(
                          (s) => s.branchId == branchId,
                          orElse: () => gsSettings.first)
                      : gsSettings.first;
                  kotPrintCount =
                      branchSettings.kotReceiptPrintCount ?? 1;
                }
              } catch (e) {
                log('Error fetching print counts: $e');
              }

              for (int copy = 0; copy < kotPrintCount; copy++) {
                if (hasIpPrinters) {
                  final activePrinters = _apiPrinters
                      .where((p) => p.isActive == true)
                      .toList();
                  final kotPrinters = activePrinters
                      .where((p) => p.isKot == true)
                      .toList();
                  final defaultPrinters = activePrinters
                      .where((p) => p.isDefault == true)
                      .toList();
                  final printAllPrinters = activePrinters
                      .where((p) => p.isPrintAll == true)
                      .toList();

                  final allKotCategoryIds = <int>{};
                  for (final printer in kotPrinters) {
                    if (printer.assignedCategories != null) {
                      allKotCategoryIds.addAll(printer
                          .assignedCategories!
                          .map((c) => c.categoryId)
                          .whereType<int>());
                    }
                  }

                  for (final printer in kotPrinters) {
                    final assignedCategoryIds = printer
                            .assignedCategories
                            ?.map((c) => c.categoryId)
                            .whereType<int>()
                            .toSet() ??
                        <int>{};

                    List<Map<String, dynamic>> itemsForPrinter;
                    if (assignedCategoryIds.isEmpty) {
                      itemsForPrinter = allItems;
                    } else {
                      itemsForPrinter =
                          allItems.where((item) {
                        final itemCategoryId =
                            item['categoryId'] as int?;
                        return itemCategoryId != null &&
                            assignedCategoryIds
                                .contains(itemCategoryId);
                      }).toList();
                    }

                    if (itemsForPrinter.isEmpty) continue;
                    final filtered =
                        Map<String, dynamic>.from(kotDetails);
                    filtered['items'] = itemsForPrinter;
                    await _printToApiPrinter(
                        printer: printer, kotDetails: filtered);
                  }

                  for (final printer in defaultPrinters) {
                    List<Map<String, dynamic>> unassignedItems;
                    if (allKotCategoryIds.isEmpty) {
                      unassignedItems = allItems;
                    } else {
                      unassignedItems =
                          allItems.where((item) {
                        final itemCategoryId =
                            item['categoryId'] as int?;
                        return itemCategoryId == null ||
                            !allKotCategoryIds
                                .contains(itemCategoryId);
                      }).toList();
                    }

                    if (unassignedItems.isEmpty) continue;
                    final filtered =
                        Map<String, dynamic>.from(kotDetails);
                    filtered['items'] = unassignedItems;
                    await _printToApiPrinter(
                        printer: printer, kotDetails: filtered);
                  }

                  for (final printer in printAllPrinters) {
                    if (allItems.isEmpty) continue;
                    await _printToApiPrinter(
                        printer: printer,
                        kotDetails: kotDetails);
                  }
                }

                if (hasBluetooth) {
                  if (_thermalPrintService.isConnected) {
                    final result = await _thermalPrintService
                        .printKotBluetooth(kotDetails,
                            is80mm: _kotIs80mm);
                    if (result.success) {
                      _printerSuccesses.add(
                          'Bluetooth: Print sent${kotPrintCount > 1 ? " (copy ${copy + 1})" : ""}');
                    } else {
                      _printerErrors.add(
                          'Bluetooth: ${result.message}');
                      btFailed = true;
                    }
                  } else {
                    _printerErrors
                        .add('Bluetooth: Not connected');
                    btFailed = true;
                  }
                }
              }

              log('KOT print complete. BT failed: $btFailed');
              if (dialogContext.mounted) {
                setDialogState(() => isPrinting = false);
              }
            });
          }

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(
                  isPrinting
                      ? Icons.print_rounded
                      : (_printerSuccesses.isNotEmpty &&
                              _printerErrors.isEmpty
                          ? Icons.check_circle
                          : Icons.warning_rounded),
                  color: isPrinting
                      ? AppColors.primaryBlueColor
                      : (_printerSuccesses.isNotEmpty &&
                              _printerErrors.isEmpty
                          ? Colors.green.shade700
                          : Colors.orange.shade700),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isPrinting
                        ? 'Printing...'
                        : (_printerSuccesses.isNotEmpty &&
                                _printerErrors.isEmpty
                            ? 'Print Sent'
                            : 'Print Status'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            content: isPrinting
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: CircularProgressIndicator(
                              strokeWidth: 3),
                        ),
                        SizedBox(height: 12),
                        Text('Connecting to printers...',
                            style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        ..._printerSuccesses.map((msg) =>
                            _printStatusRow(
                                msg, Colors.green)),
                        ..._printerErrors.map((msg) =>
                            _printStatusRow(
                                msg, Colors.red)),
                      ],
                    ),
                  ),
            actions: isPrinting
                ? []
                : [
                    ElevatedButton(
                      onPressed: () =>
                          Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(8)),
                      ),
                      child: const Text('OK',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
          );
        },
      ),
    );
  }

  Widget _printStatusRow(String message, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            color == Colors.green ? Icons.check : Icons.close,
            color: color,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: color)),
          ),
        ],
      ),
    );
  }

  Future<void> _printToApiPrinter({
    required KotPrinterListResponseModel printer,
    required Map<String, dynamic> kotDetails,
  }) async {
    final addressParts = (printer.address ?? '').split(':');
    final ip = addressParts.isNotEmpty ? addressParts[0] : '';
    final port = addressParts.length > 1
        ? (int.tryParse(addressParts[1]) ?? 9100)
        : 9100;
    final name = printer.name ?? 'Unknown Printer';

    if (ip.isEmpty) {
      _printerErrors.add('$name: Invalid IP');
      _failedApiPrinters.add(printer);
      return;
    }

    const maxRetries = 3;
    PrintResult? lastResult;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        lastResult = await _thermalPrintService.printKotToIP(
          ip: ip,
          port: port,
          kotData: kotDetails,
          is80mm: _kotIs80mm,
        );

        if (lastResult.success) {
          _printerSuccesses.add('$name: Print sent');
          return;
        }
      } catch (e) {
        lastResult = PrintResult.error('$e');
      }

      if (attempt < maxRetries) {
        await Future.delayed(const Duration(milliseconds: 800));
      }
    }

    _printerErrors.add('$name: ${lastResult?.message ?? 'Unknown error'}');
    _failedApiPrinters.add(printer);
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

    if (!hasCashIpPrinters && !hasBluetooth) return;
    if (!mounted) return;

    ReceiptData? receiptData;
    ReceiptTemplateModel? template;

    try {
      template = await _getReceiptTemplate();
      final storeDetails = await _getStoreDetails();
      final branchDetails =
          branchId != null ? await _getBranchDetails(branchId) : null;

      receiptData = await _buildReceiptDataFromQuickBill(
        kotDetails: kotDetails,
        storeDetails: storeDetails,
        branchDetails: branchDetails,
        billNo: billNo,
        billCreatedAt: billCreatedAt,
        paymentMethod: paymentMethod,
      );
    } catch (e) {
      log('Cash Receipt: Error preparing data: $e');
    }

    if (receiptData == null || template == null || !mounted) return;

    final printCounts = await _fetchPrintCounts();
    final cashPrintCount = printCounts['cashReceiptPrintCount'] ?? 1;

    for (int copy = 0; copy < cashPrintCount; copy++) {
      for (final printer in cashPrinters) {
        final addressParts = (printer.address ?? '').split(':');
        final ip = addressParts.isNotEmpty ? addressParts[0] : '';
        final port = addressParts.length > 1
            ? (int.tryParse(addressParts[1]) ?? 9100)
            : 9100;

        if (ip.isNotEmpty) {
          try {
            await _thermalPrintService.printReceiptToIP(
              ip: ip,
              port: port,
              receiptData: receiptData,
              template: template,
            );
          } catch (e) {
            log('Cash receipt print error: $e');
          }
        }
      }

      if (hasBluetooth && _thermalPrintService.isConnected) {
        try {
          await _thermalPrintService.printReceipt(
            receiptData: receiptData,
            template: template,
          );
        } catch (e) {
          log('Bluetooth cash receipt error: $e');
        }
      }
    }
  }

  Future<Map<String, int>> _fetchPrintCounts() async {
    try {
      final controller = context.read<GeneralSettingsController>();
      await controller.fetchGeneralSettings(context: context);
      final settings = controller.getGeneralSettings;
      final branchId =
          context.read<KotController>().selectedBranchId;
      if (settings.isNotEmpty && branchId != null) {
        final branchSettings = settings.firstWhere(
          (s) => s.branchId == branchId,
          orElse: () => settings.first,
        );
        return {
          'kotReceiptPrintCount':
              branchSettings.kotReceiptPrintCount ?? 1,
          'cashReceiptPrintCount':
              branchSettings.cashReceiptPrintCount ?? 1,
        };
      } else if (settings.isNotEmpty) {
        return {
          'kotReceiptPrintCount':
              settings.first.kotReceiptPrintCount ?? 1,
          'cashReceiptPrintCount':
              settings.first.cashReceiptPrintCount ?? 1,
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
      showTaxBreakdown:
          api.showTaxBreakdown ?? template.showTaxBreakdown,
      showAmountInWords:
          api.showAmountInWords ?? template.showAmountInWords,
      showCashReceived:
          api.showCashReceived ?? template.showCashReceived,
      showBalanceGiven:
          api.showBalanceGiven ?? template.showBalanceGiven,
      header: template.header.copyWith(
        showStoreName: apiHeader?.showStoreName ??
            template.header.showStoreName,
        showStoreAddress: apiHeader?.showStoreAddress ??
            template.header.showStoreAddress,
        showStorePhone: apiHeader?.showStorePhone ??
            template.header.showStorePhone,
        showGstNumber: apiHeader?.showGstNumber ??
            template.header.showGstNumber,
        showCustomerName: apiHeader?.showCustomerName ??
            template.header.showCustomerName,
      ),
      itemConfig: template.itemConfig.copyWith(
        showHsn:
            cols?.showHsn ?? template.itemConfig.showHsn,
        showMrp: cols?.showMrp ??
            api.showMrp ??
            template.itemConfig.showMrp,
        showRate:
            cols?.showRate ?? template.itemConfig.showRate,
      ),
      footer: template.footer.copyWith(
        showThankYouMessage: footer?.showThankYouMessage ??
            template.footer.showThankYouMessage,
        thankYouMessage: footer?.thankYouMessage ??
            template.footer.thankYouMessage,
        showReturnPolicy: footer?.showReturnPolicy ??
            template.footer.showReturnPolicy,
        returnPolicyText: footer?.returnPolicyText ??
            template.footer.returnPolicyText,
        customMessage: footer?.customMessage,
      ),
    );
  }

  Future<GetStoreDetails?> _getStoreDetails() async {
    try {
      final ctrl = Provider.of<CompanySettingsController>(
          context,
          listen: false);
      if (ctrl.getStoreDetails.isNotEmpty) {
        return ctrl.getStoreDetails.first;
      }
      final api = ApiProvider();
      final storeId = await SecureStorage.getStoreId();
      if (storeId != null && storeId.isNotEmpty) {
        final resp = await api.get('/api/StoreSetup/$storeId',
            requiresAuth: true);
        if (resp != null) return GetStoreDetails.fromJson(resp);
      } else {
        final resp =
            await api.get('/api/StoreSetup', requiresAuth: true);
        final list = getStoreDetailsFromJson(jsonEncode(resp));
        if (list.isNotEmpty) return list.first;
      }
    } catch (e) {
      log('Cash Receipt: store details error: $e');
    }
    // Fallback: load store details from local DB
    try {
      final dao = StoreDataDao(AppDatabase.instance);
      final store = await dao.getFirstStore();
      if (store != null) {
        return GetStoreDetails(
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
      log('Cash Receipt: local DB store fallback error: $e');
    }
    return null;
  }

  Future<Branch?> _getBranchDetails(int branchId) async {
    try {
      final resp = await ApiProvider()
          .get('/api/Branch', requiresAuth: true);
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

  Future<ReceiptData> _buildReceiptDataFromQuickBill({
    required Map<String, dynamic> kotDetails,
    GetStoreDetails? storeDetails,
    Branch? branchDetails,
    String? billNo,
    String? billCreatedAt,
    String? paymentMethod,
  }) async {
    final itemsList =
        (kotDetails['items'] as List<dynamic>?) ?? [];
    final items = itemsList
        .where((item) =>
            (item['status'] as String?)?.toLowerCase() !=
            'cancelled')
        .toList();

    final invoiceNo =
        (kotDetails['invoiceNumber'] as String?) ??
            billNo ??
            (kotDetails['kotNo'] as String?) ??
            'N/A';
    final customerName =
        (kotDetails['customerName'] as String?)?.trim();
    final subtotal =
        (kotDetails['subtotal'] as num?)?.toDouble() ?? 0.0;
    final tax = (kotDetails['tax'] as num?)?.toDouble() ?? 0.0;
    final total =
        (kotDetails['total'] as num?)?.toDouble() ?? 0.0;

    // Look up MRP from local Items DB (API doesn't return MRP)
    final itemDao = ItemDao(AppDatabase.instance);
    final mrpMap = <int, double>{};
    for (final item in items) {
      final itemId = (item['itemId'] as num?)?.toInt();
      if (itemId != null && !mrpMap.containsKey(itemId)) {
        try {
          final dbItem = await itemDao.getById(itemId);
          mrpMap[itemId] = dbItem.mrp;
        } catch (_) {}
      }
    }

    final receiptItems = items.map((item) {
      final itemId = (item['itemId'] as num?)?.toInt();
      final mrp =
          (itemId != null ? mrpMap[itemId] : null) ??
          (item['mrp'] as num?)?.toDouble() ??
          (item['rate'] as num?)?.toDouble() ?? 0.0;
      final rate =
          (item['rate'] as num?)?.toDouble() ?? 0.0;
      final qty =
          (item['quantity'] as num?)?.toDouble() ?? 0.0;
      final amount =
          (item['amount'] as num?)?.toDouble() ?? (rate * qty);
      final taxPercent =
          (item['taxPercent'] as num?)?.toDouble() ?? 0.0;
      final taxAmount =
          (item['tax'] as num?)?.toDouble() ?? 0.0;
      final discountPercent =
          (item['discountPercent'] as num?)?.toDouble() ?? 0.0;
      final savings = (mrp - rate) * qty;

      String name =
          (item['itemName'] as String?) ?? 'Unknown Item';
      final variantName = item['variantName'] as String?;
      if (variantName != null && variantName.isNotEmpty) {
        name = '$name ($variantName)';
      }
      return ReceiptItemData(
        name: name,
        quantity: qty,
        mrp: mrp,
        rate: rate,
        amount: amount,
        discountPercent: discountPercent,
        discountAmount: 0.0,
        taxPercent: taxPercent,
        taxAmount: taxAmount,
        savings: savings > 0 ? savings : 0.0,
        note: item['note'] as String?,
      );
    }).toList();

    final discountAmount = items.fold(0.0, (sum, item) {
      final quantity =
          (item['quantity'] as num?)?.toDouble() ?? 0.0;
      final rate =
          (item['rate'] as num?)?.toDouble() ?? 0.0;
      final dp =
          (item['discountPercent'] as num?)?.toDouble() ?? 0.0;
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
      if (branchDetails.address?.isNotEmpty == true) {
        parts.add(branchDetails.address!);
      }
      if (branchDetails.city?.isNotEmpty == true) {
        parts.add(branchDetails.city!);
      }
      if (branchDetails.state?.isNotEmpty == true) {
        parts.add(branchDetails.state!);
      }
      if (branchDetails.pincode?.isNotEmpty == true) {
        parts.add(branchDetails.pincode!);
      }
      fullAddress = parts.join(', ');
    }

    String? logoPath;
    final storeLogo = storeDetails?.logo;
    if (storeLogo != null && storeLogo.isNotEmpty) {
      if (storeLogo.startsWith('http')) {
        logoPath = storeLogo;
      } else if (storeLogo.startsWith('assets/')) {
        logoPath = storeLogo;
      } else {
        // Server-relative path (e.g. '/uploads/...' or 'uploads/...')
        logoPath = storeLogo.startsWith('/')
            ? '${ApiEndpoint.baseUrl}$storeLogo'
            : '${ApiEndpoint.baseUrl}/$storeLogo';
      }
    }

    final qrCodeData =
        'upi://pay?pa=store@upi&pn=${Uri.encodeComponent(storeName)}&am=${total.toStringAsFixed(2)}&tn=$invoiceNo';

    final orderTypeName =
        kotDetails['orderTypeName'] as String? ?? '';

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
      totalMrp: receiptItems.fold(0.0, (sum, item) => sum + (item.mrp * item.quantity)),
      totalSavings: receiptItems.fold(0.0, (sum, item) => sum + item.savings),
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
}
