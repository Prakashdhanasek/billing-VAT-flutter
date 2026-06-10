import 'package:accounting_flutter/model/request_model/master_request_model/add_customers_request_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/widgets/dashed_line_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class PosCartItemsWidget extends StatefulWidget {
  final Map<int, CartItem> cartItems;
  final Function(int? customerId, bool isWalkIn)? onCustomerChanged;
  final bool canUpdatePrice;
  final bool canManageDiscount;
  final int? branchId;
  final bool branchNegativeStockEntry;
  final int? initialCustomerId;
  final VoidCallback? onAddMoreItems;
  final VoidCallback? onDeleteLastItem;

  const PosCartItemsWidget({
    super.key,
    required this.cartItems,
    this.onCustomerChanged,
    this.canUpdatePrice = false,
    this.canManageDiscount = false,
    this.branchId,
    this.branchNegativeStockEntry = false,
    this.initialCustomerId,
    this.onAddMoreItems,
    this.onDeleteLastItem,
  });

  @override
  State<PosCartItemsWidget> createState() => _PosCartItemsWidgetState();
}

class _PosCartItemsWidgetState extends State<PosCartItemsWidget> {
  int? _selectedCustomerId;
  bool _isWalkIn = true; // Default to Walk-In
  final TextEditingController _customerTextController = TextEditingController();
  int _customerResetCounter = 0;
  final Map<int, bool> _serialExpanded = {};
  final Map<int, String> _serialSearchQuery = {};
  final Map<int, TextEditingController> _serialSearchControllers = {};
  final Map<int, bool> _invoiceSerialExpanded = {};

  void _notifyCustomerChange() {
    if (widget.onCustomerChanged != null) {
      widget.onCustomerChanged!(_selectedCustomerId, _isWalkIn);
    }
  }

  @override
  void initState() {
    super.initState();

    // Initialize from initialCustomerId if provided
    if (widget.initialCustomerId != null && widget.initialCustomerId! > 0) {
      _selectedCustomerId = widget.initialCustomerId;
      _isWalkIn = false;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notifyCustomerChange();

      final customerController = Provider.of<CustomerController>(
        context,
        listen: false,
      );
      if (customerController.allCustomers.isEmpty) {
        customerController.getCustomers(context: context);
      }
    });
  }

  @override
  void didUpdateWidget(PosCartItemsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCustomerId != oldWidget.initialCustomerId) {
      setState(() {
        if (widget.initialCustomerId != null && widget.initialCustomerId! > 0) {
          _selectedCustomerId = widget.initialCustomerId;
          _isWalkIn = false;
        } else {
          _selectedCustomerId = null;
          _isWalkIn = true;
        }
        _customerTextController.clear();
        _customerResetCounter++;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _notifyCustomerChange();
      });
    }
  }

  @override
  void dispose() {
    _customerTextController.dispose();
    for (final c in _serialSearchControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    double buttonSize = height < 600 ? 28 : 32;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Use actual available width instead of full screen width
        final width = constraints.maxWidth > 0
            ? constraints.maxWidth
            : screenWidth;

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
              Padding(
                padding: EdgeInsets.all(width * 0.04),
                child: Row(
                  children: [
                    Expanded(child: _buildCustomerDropdown(width)),
                    SizedBox(width: width * 0.02),
                    _buildQuickAddButton(),
                    SizedBox(width: width * 0.02),
                    WalkInWidget(),
                  ],
                ),
              ),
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

              // Item List
              Consumer<PosSaleController>(
                builder: (context, controller, child) {
                  final cartItemsList = widget.cartItems.values.toList();

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cartItemsList.length,
                    separatorBuilder: (context, index) => Padding(
                      padding: EdgeInsets.symmetric(horizontal: width * 0.04),
                      child: CustomPaint(
                        size: Size(double.infinity, 1),
                        painter: DashedLinePainter(color: Colors.grey[300]!),
                      ),
                    ),
                    itemBuilder: (context, index) {
                      final cartItem = cartItemsList[index];
                      final item = cartItem.item;
                      // Use controller to get display name (supports regional name toggle)
                      final String name = controller.getItemDisplayName(item, variantName: cartItem.variantName);
                      // For exclusive items show base price, for inclusive show unitPrice
                      final double price = cartItem.isInclusive
                          ? cartItem.unitPrice
                          : cartItem.basePricePerUnit;
                      final double quantity = cartItem.quantity;

                      return Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.04,
                          vertical: height * 0.015,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Item Number & Name & Price
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: height * 0.005,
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
                                              text: name,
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
                                      Padding(
                                        padding: EdgeInsets.only(
                                          left: width * 0.04,
                                        ),
                                        child: widget.canUpdatePrice
                                            ? SizedBox(
                                                width: width * 0.3,
                                                height: 34,
                                                child: TextFormField(
                                                  key: ValueKey(
                                                    'price_${item.id}',
                                                  ),
                                                  initialValue: price
                                                      .toStringAsFixed(0),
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
                                                      AppColors
                                                          .primaryBlueColor,
                                                    ),
                                                    isDense: true,
                                                    contentPadding:
                                                        EdgeInsets.symmetric(
                                                          horizontal:
                                                              width * 0.02,
                                                          vertical:
                                                              height * 0.008,
                                                        ),
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .primaryBlueColor,
                                                      ),
                                                    ),
                                                    enabledBorder: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .primaryBlueColor,
                                                      ),
                                                    ),
                                                    focusedBorder: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .primaryBlueColor,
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
                                                    final newPrice =
                                                        double.tryParse(
                                                          value,
                                                        ) ??
                                                        0.0;
                                                    if (newPrice > 0) {
                                                      double inclusivePrice;
                                                      if (cartItem.isInclusive) {
                                                        // Inclusive: user enters inclusive price directly
                                                        inclusivePrice = newPrice;
                                                      } else {
                                                        // Exclusive: user enters base price, convert to inclusive
                                                        final taxRate = (item.tax ?? 0) / 100;
                                                        inclusivePrice = newPrice * (1 + taxRate);
                                                      }
                                                      controller
                                                          .updateItemPrice(
                                                            cartItem.cartId ??
                                                                item.id,
                                                            inclusivePrice,
                                                          );
                                                    }
                                                  },
                                                ),
                                              )
                                            : AppText(
                                                text:
                                                    "₹${price.toStringAsFixed(0)}",
                                                style: appTextStyle(
                                                  12,
                                                  FontWeight.w600,
                                                  AppColors.primaryBlueColor,
                                                ),
                                              ),
                                      ),
                                      // Discount Field
                                      if (widget.canManageDiscount)
                                        Padding(
                                          padding: EdgeInsets.only(
                                            left: width * 0.04,
                                            top: height * 0.005,
                                          ),
                                          child: Row(
                                            children: [
                                              AppText(
                                                text: "Disc:",
                                                style: appTextStyle(
                                                  11,
                                                  FontWeight.w500,
                                                  AppColors.mediumGrey,
                                                ),
                                              ),
                                              SizedBox(width: width * 0.02),
                                              SizedBox(
                                                width: width * 0.22,
                                                height: 34,
                                                child: TextFormField(
                                                  key: ValueKey(
                                                    'discount_${item.id}',
                                                  ),
                                                  initialValue:
                                                      cartItem.discount > 0
                                                      ? cartItem.discount
                                                            .toString()
                                                      : '',
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                        decimal: true,
                                                      ),
                                                  decoration: InputDecoration(
                                                    hintText: '0',
                                                    suffixText: '%',
                                                    suffixStyle: appTextStyle(
                                                      11,
                                                      FontWeight.w600,
                                                      AppColors
                                                          .primaryTextColor,
                                                    ),
                                                    isDense: true,
                                                    contentPadding:
                                                        EdgeInsets.symmetric(
                                                          horizontal:
                                                              width * 0.02,
                                                          vertical:
                                                              height * 0.008,
                                                        ),
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .hintTextColor,
                                                      ),
                                                    ),
                                                    enabledBorder:
                                                        OutlineInputBorder(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                6,
                                                              ),
                                                          borderSide: BorderSide(
                                                            color: AppColors
                                                                .hintTextColor,
                                                          ),
                                                        ),
                                                    focusedBorder: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      borderSide: BorderSide(
                                                        color: AppColors
                                                            .primaryBlueColor,
                                                      ),
                                                    ),
                                                  ),
                                                  style: appTextStyle(
                                                    11,
                                                    FontWeight.w500,
                                                    AppColors.primaryTextColor,
                                                  ),
                                                  onChanged: (value) {
                                                    final discount =
                                                        double.tryParse(
                                                          value,
                                                        ) ??
                                                        0.0;
                                                    controller.updateDiscount(
                                                      cartItem.cartId ??
                                                          item.id,
                                                      discount,
                                                    );
                                                  },
                                                ),
                                              ),
                                              if (cartItem.discount > 0) ...[
                                                SizedBox(width: width * 0.02),
                                                AppText(
                                                  text:
                                                      "(-₹${cartItem.discountAmount.toStringAsFixed(2)})",
                                                  style: appTextStyle(
                                                    10,
                                                    FontWeight.w500,
                                                    Colors.red,
                                                  ),
                                                ),
                                              ],
                                            ],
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
                                    spacing: 4,
                                    children: [
                                      // Minus Button
                                      GestureDetector(
                                        onTap: () {
                                          // Check if this is the last item with quantity 1
                                          if (widget.onDeleteLastItem != null &&
                                              widget.cartItems.length == 1 &&
                                              quantity <= 1) {
                                            widget.onDeleteLastItem!();
                                            return;
                                          }
                                          controller.removeFromCart(
                                            cartItem.cartId ?? item.id,
                                          );
                                        },
                                        child: Container(
                                          height: buttonSize,
                                          width: buttonSize,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(
                                              color: AppColors.hintTextColor,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.grey.withOpacity(
                                                  0.2,
                                                ),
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
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          border: Border.all(
                                            color: AppColors.hintTextColor,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.grey.withOpacity(
                                                0.2,
                                              ),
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
                                        onTap: () =>
                                            controller.incrementCartItem(
                                              cartItem.cartId ?? item.id,
                                              branchNegativeStockEntry: widget
                                                  .branchNegativeStockEntry,
                                            ),
                                        child: Container(
                                          height: buttonSize,
                                          width: buttonSize,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(
                                              color: AppColors.hintTextColor,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.grey.withOpacity(
                                                  0.2,
                                                ),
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

                                      // Delete Button
                                      GestureDetector(
                                        onTap: () {
                                          // Check if this is the last item in cart
                                          if (widget.onDeleteLastItem != null &&
                                              widget.cartItems.length == 1) {
                                            widget.onDeleteLastItem!();
                                            return;
                                          }
                                          // Remove item completely from cart
                                          final cartId =
                                              cartItem.cartId ?? item.id;
                                          if (cartId != null) {
                                            final currentQty = controller
                                                .getItemQuantity(cartId);
                                            for (
                                              int i = 0;
                                              i < currentQty;
                                              i++
                                            ) {
                                              controller.removeFromCart(cartId);
                                            }
                                          }
                                        },
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: Colors.red[50],

                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(
                                              color: Colors.red[300]!,
                                            ),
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
                            if (item.serialNumberAvailable == true)
                              _buildSerialNumbersSection(
                                controller: controller,
                                cartItem: cartItem,
                                width: width,
                                height: height,
                              ),
                            if (cartItem.invoiceSerialNumbers.isNotEmpty)
                              _buildInvoiceSerialNumbersSection(
                                cartItem: cartItem,
                                width: width,
                                height: height,
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),

              SizedBox(height: height * 0.02),

              // Add Item Button - Compact Dashed Style
              Padding(
                padding: EdgeInsets.symmetric(horizontal: width * 0.05),
                child: GestureDetector(
                  onTap: () {
                    if (widget.onAddMoreItems != null) {
                      widget.onAddMoreItems!();
                    } else {
                      Navigator.pop(context);
                    }
                  },
                  child: CustomPaint(
                    painter: DashedBorderPainter(
                      color: AppColors.primaryBlueColor.withOpacity(0.4),
                      strokeWidth: 1,
                      dashWidth: 6,
                      dashSpace: 3,
                      radius: 10,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            color: AppColors.primaryBlueColor,
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Text(
                            "Add More Items",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primaryBlueColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: height * 0.012),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCustomerDropdown(double width) {
    return Consumer<CustomerController>(
      builder: (context, controller, child) {
        final customers = controller.allCustomers;

        // Resolve initial display value for the Autocomplete
        String initialText = '';
        if (_selectedCustomerId != null && !_isWalkIn) {
          final match = customers
              .where((c) => (c as dynamic).id == _selectedCustomerId)
              .firstOrNull;
          if (match != null) {
            initialText = (match as dynamic).name ?? '';
          }
        }

        return Autocomplete<Object>(
          key: ValueKey(
            '$_customerResetCounter-$_selectedCustomerId-${customers.length}',
          ),
          initialValue: TextEditingValue(text: initialText),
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
              _notifyCustomerChange();
            });
          },
          fieldViewBuilder:
              (context, textEditingController, focusNode, onFieldSubmitted) {
                // Clear text when Walk In is selected
                if (_isWalkIn && textEditingController.text.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    textEditingController.clear();
                  });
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
                  constraints: BoxConstraints(maxHeight: 200, maxWidth: 400),
                  width: width * 0.85,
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

  Widget _buildInvoiceSerialNumbersSection({
    required CartItem cartItem,
    required double width,
    required double height,
  }) {
    final cartKey = cartItem.cartId ?? cartItem.item.id;
    if (cartKey == null) return const SizedBox.shrink();

    final serials = cartItem.invoiceSerialNumbers;
    final expanded = _invoiceSerialExpanded[cartKey] ?? false;

    return Padding(
      padding: EdgeInsets.only(top: height * 0.01, left: width * 0.04),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () {
                setState(() {
                  _invoiceSerialExpanded[cartKey] = !expanded;
                });
              },
              child: Row(
                children: [
                  Icon(
                    Icons.qr_code_rounded,
                    size: 16,
                    color: Colors.blue.shade700,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Serial Numbers',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.blue.shade800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${serials.length}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: Colors.blue.shade700,
                    size: 20,
                  ),
                ],
              ),
            ),
            if (expanded) ...[
              const SizedBox(height: 8),
              const Divider(height: 1, thickness: 1),
              const SizedBox(height: 8),
              ...serials.asMap().entries.map((entry) {
                final index = entry.key;
                final serial = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.blue.shade800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          serial,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primaryTextColor,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _showEditInvoiceSerialDialog(
                          cartItem: cartItem,
                          index: index,
                          currentSerial: serial,
                        ),
                        child: Icon(
                          Icons.edit_rounded,
                          size: 16,
                          color: Colors.blue.shade600,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  void _showEditInvoiceSerialDialog({
    required CartItem cartItem,
    required int index,
    required String currentSerial,
  }) {
    final remainingSerials = cartItem.remainingSerialNumbers
        .where((s) =>
            !cartItem.invoiceSerialNumbers.contains(s) || s == currentSerial)
        .toList();

    if (remainingSerials.isEmpty) {
      // Fallback to text field if no remaining serials available
      _showManualSerialEditDialog(
        cartItem: cartItem,
        index: index,
        currentSerial: currentSerial,
      );
      return;
    }

    String? selectedSerial;
    String searchQuery = '';
    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final filteredSerials = searchQuery.isEmpty
                ? remainingSerials
                : remainingSerials
                    .where((s) =>
                        s.toLowerCase().contains(searchQuery.toLowerCase()))
                    .toList();

            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'Edit Serial Number',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryTextColor,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current: $currentSerial',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Search field
                  TextField(
                    autofocus: false,
                    onChanged: (value) {
                      setDialogState(() {
                        searchQuery = value.trim();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search serial number',
                      hintStyle: TextStyle(
                          fontSize: 13, color: Colors.grey.shade500),
                      prefixIcon: Icon(Icons.search,
                          size: 20, color: Colors.grey.shade500),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Available Serial Numbers',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (filteredSerials.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No matching serial numbers',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade500),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: filteredSerials.map((serial) {
                            final isSelected = selectedSerial == serial;
                            return GestureDetector(
                              onTap: () {
                                setDialogState(() {
                                  selectedSerial = serial;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primaryBlueColor
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primaryBlueColor
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Text(
                                  serial,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.primaryTextColor,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: selectedSerial != null
                      ? () {
                          Navigator.pop(dialogContext);
                          setState(() {
                            cartItem.invoiceSerialNumbers[index] =
                                selectedSerial!;
                            if (index <
                                cartItem.selectedSerialNumbers.length) {
                              cartItem.selectedSerialNumbers[index] =
                                  selectedSerial!;
                            }
                          });
                        }
                      : null,
                  child: Text(
                    'Save',
                    style: TextStyle(
                      color: selectedSerial != null
                          ? AppColors.primaryBlueColor
                          : Colors.grey,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showManualSerialEditDialog({
    required CartItem cartItem,
    required int index,
    required String currentSerial,
  }) {
    final editController = TextEditingController(text: currentSerial);
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Edit Serial Number',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryTextColor,
            ),
          ),
          content: TextField(
            controller: editController,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Serial Number ${index + 1}',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final newSerial = editController.text.trim();
                Navigator.pop(dialogContext);
                if (newSerial.isNotEmpty) {
                  setState(() {
                    cartItem.invoiceSerialNumbers[index] = newSerial;
                    if (index < cartItem.selectedSerialNumbers.length) {
                      cartItem.selectedSerialNumbers[index] = newSerial;
                    }
                  });
                }
              },
              child: Text(
                'Save',
                style: TextStyle(color: AppColors.primaryBlueColor),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSerialNumbersSection({
    required PosSaleController controller,
    required CartItem cartItem,
    required double width,
    required double height,
  }) {
    final cartKey = cartItem.cartId ?? cartItem.item.id;
    if (cartKey == null) return const SizedBox.shrink();

    final availableSerials = controller.getAvailableSerialNumbersForCartItem(
      cartKey,
    );
    final selectedSerials = controller.getSelectedSerialNumbers(cartKey);
    final requiredQty = cartItem.quantity.toInt().clamp(0, 999);
    final expanded = _serialExpanded[cartKey] ?? false;
    final searchQuery = _serialSearchQuery[cartKey] ?? '';
    final filteredSerials = searchQuery.isEmpty
        ? availableSerials
        : availableSerials
            .where((s) => s.toLowerCase().contains(searchQuery.toLowerCase()))
            .toList();

    return Padding(
      padding: EdgeInsets.only(top: height * 0.01, left: width * 0.04),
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
            if (expanded) ...[
              const SizedBox(height: 8),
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

    final customerData = AddCustomersRequestModel(
      name: name,
      mobileNumber: mobileNumber,
      email: '',
      location: '',
      creditLimit: 0,
      openingBalance: 0,
      gstin: '',
      branchId: widget.branchId ?? 0,
    );

    await customerController.addCustomer(
      context: context,
      customerData: customerData,
    );

    // Find the newly added customer and select them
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
          _notifyCustomerChange();
        });
      }
    }
  }

  Widget WalkInWidget() {
    return GestureDetector(
      onTap: () {
        // Unfocus the text field to hide keyboard and dropdown
        FocusScope.of(context).unfocus();
        setState(() {
          _isWalkIn = true;
          _selectedCustomerId = null;
          _customerTextController.clear();
          _notifyCustomerChange();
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
}

// Custom painter for dashed border
class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;
  final double radius;

  DashedBorderPainter({
    required this.color,
    this.strokeWidth = 1.5,
    this.dashWidth = 8,
    this.dashSpace = 4,
    this.radius = 12,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius),
        ),
      );

    final dashPath = Path();
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final start = distance;
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        dashPath.addPath(metric.extractPath(start, end), Offset.zero);
        distance += dashWidth + dashSpace;
      }
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
