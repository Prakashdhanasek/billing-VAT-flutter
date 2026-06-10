import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/widgets/dashed_line_widget.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class CartItemsWidget extends StatelessWidget {
  final VoidCallback? onAddMoreItems;
  final bool canManageDiscount;

  const CartItemsWidget({
    super.key,
    this.onAddMoreItems,
    this.canManageDiscount = false,
  });

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    double buttonSize = isTablet ? 36 : (height < 600 ? 28 : 32);

    return Consumer<KotController>(
      builder: (context, controller, child) {
        final cartEntries = controller.cart.entries.toList();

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
                    Expanded(
                      flex: 3,
                      child: AppText(
                        text: "Description",
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ),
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
              Divider(
                height: 1,
                thickness: 1,
                color: AppColors.hintTextColor,
              ),

              // Empty Cart State
              if (cartEntries.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: height * 0.04),
                  child: Column(
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 48,
                        color: Colors.grey.shade300,
                      ),
                      SizedBox(height: 12),
                      AppText(
                        text: "No items in cart",
                        style: appTextStyle(
                          14,
                          FontWeight.w500,
                          AppColors.hintTextColor,
                        ),
                      ),
                    ],
                  ),
                ),

              // Item List
              if (cartEntries.isNotEmpty)
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cartEntries.length,
                  separatorBuilder: (context, index) => Padding(
                    padding: EdgeInsets.symmetric(horizontal: width * 0.04),
                    child: CustomPaint(
                      size: Size(double.infinity, 1),
                      painter: DashedLinePainter(color: Colors.grey[300]!),
                    ),
                  ),
                  itemBuilder: (context, index) {
                    final entry = cartEntries[index];
                    final cartItem = entry.value;
                    final itemName = cartItem.displayName.capitalizeFirst();
                    final price = cartItem.unitPrice;
                    final quantity = cartItem.quantity;

                    return Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: width * 0.04,
                        vertical: height * 0.015,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Row 1: Item name + Qty controls + Delete
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Item Number & Name & Price
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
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
                                            text: itemName,
                                            maxLines: 2,
                                            overflow:
                                                TextOverflow.ellipsis,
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
                                    Padding(
                                      padding: EdgeInsets.only(
                                          left: width * 0.04),
                                      child: Row(
                                        children: [
                                          AppText(
                                            text:
                                                "₹${price.toStringAsFixed(0)}",
                                            style: appTextStyle(
                                              12,
                                              FontWeight.w600,
                                              AppColors.primaryBlueColor,
                                            ),
                                          ),
                                          if (quantity > 1) ...[
                                            AppText(
                                              text:
                                                  " × ${quantity % 1 == 0 ? quantity.toInt() : quantity.toStringAsFixed(2)}",
                                              style: appTextStyle(
                                                11,
                                                FontWeight.w500,
                                                AppColors.mediumGrey,
                                              ),
                                            ),
                                            AppText(
                                              text:
                                                  " = ₹${cartItem.totalPrice.toStringAsFixed(0)}",
                                              style: appTextStyle(
                                                12,
                                                FontWeight.w600,
                                                AppColors
                                                    .primaryTextColor,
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
                                  children: [
                                    // Minus Button
                                    GestureDetector(
                                      onTap: () {
                                        controller
                                            .removeFromCart(entry.key);
                                      },
                                      child: Container(
                                        height: buttonSize,
                                        width: buttonSize,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color:
                                                AppColors.hintTextColor,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.grey
                                                  .withOpacity(0.2),
                                              spreadRadius: 1,
                                              blurRadius: 2,
                                              offset:
                                                  const Offset(0, 1),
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

                                    SizedBox(width: 4),

                                    // Quantity Display (tappable to edit)
                                    GestureDetector(
                                      onTap: () =>
                                          _showQuantityDialog(
                                        context,
                                        controller,
                                        entry.key,
                                        cartItem.item,
                                        quantity,
                                      ),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: width * 0.03,
                                        ),
                                        height: buttonSize,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color:
                                                AppColors.hintTextColor,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.grey
                                                  .withOpacity(0.2),
                                              spreadRadius: 1,
                                              blurRadius: 2,
                                              offset:
                                                  const Offset(0, 1),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: AppText(
                                            text: quantity % 1 == 0
                                                ? quantity
                                                    .toInt()
                                                    .toString()
                                                : quantity
                                                    .toStringAsFixed(
                                                        2),
                                            style: appTextStyle(
                                              12,
                                              FontWeight.w600,
                                              AppColors
                                                  .primaryTextColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    SizedBox(width: 4),

                                    // Plus Button
                                    GestureDetector(
                                      onTap: () {
                                        if (cartItem.variant != null) {
                                          controller.addVariantToCart(
                                              cartItem.item,
                                              cartItem.variant!);
                                        } else {
                                          controller
                                              .addToCart(cartItem.item);
                                        }
                                      },
                                      child: Container(
                                        height: buttonSize,
                                        width: buttonSize,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color:
                                                AppColors.hintTextColor,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.grey
                                                  .withOpacity(0.2),
                                              spreadRadius: 1,
                                              blurRadius: 2,
                                              offset:
                                                  const Offset(0, 1),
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

                                    SizedBox(width: 4),

                                    // Delete Button
                                    GestureDetector(
                                      onTap: () {
                                        controller.setItemQuantity(
                                            entry.key, 0);
                                      },
                                      child: Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: Colors.red[50],
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                              color: Colors.red[300]!),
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

                          SizedBox(height: height * 0.008),

                          // Row 2: Discount + Note icon
                          Padding(
                            padding:
                                EdgeInsets.only(left: width * 0.04),
                            child: Row(
                              children: [
                                // Discount field
                                if (canManageDiscount) ...[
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
                                    width: width * 0.2,
                                    height: height * 0.035,
                                    child: TextFormField(
                                      key: ValueKey(
                                          'discount_${entry.key}'),
                                      initialValue:
                                          cartItem.discount > 0
                                              ? cartItem.discount
                                                  .toString()
                                              : '',
                                      keyboardType:
                                          const TextInputType
                                              .numberWithOptions(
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
                                        border:
                                            OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius
                                                  .circular(6),
                                          borderSide: BorderSide(
                                            color: AppColors
                                                .hintTextColor,
                                          ),
                                        ),
                                        enabledBorder:
                                            OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius
                                                  .circular(6),
                                          borderSide: BorderSide(
                                            color: AppColors
                                                .hintTextColor,
                                          ),
                                        ),
                                        focusedBorder:
                                            OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius
                                                  .circular(6),
                                          borderSide: BorderSide(
                                            color: AppColors
                                                .primaryBlueColor,
                                          ),
                                        ),
                                      ),
                                      style: appTextStyle(
                                        11,
                                        FontWeight.w500,
                                        AppColors
                                            .primaryTextColor,
                                      ),
                                      onChanged: (value) {
                                        final discount =
                                            double.tryParse(
                                                    value) ??
                                                0.0;
                                        controller.updateDiscount(
                                          entry.key,
                                          discount,
                                        );
                                      },
                                    ),
                                  ),
                                  if (cartItem.discount >
                                      0) ...[
                                    SizedBox(
                                        width: width * 0.02),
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
                                Spacer(),
                                // Note icon
                                GestureDetector(
                                  onTap: () =>
                                      _showItemNoteDialog(
                                    context,
                                    controller,
                                    entry.key,
                                    cartItem.note,
                                  ),
                                  child: Container(
                                    padding: EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color:
                                          cartItem.note.isNotEmpty
                                              ? AppColors.primaryBlueColor
                                                  .withOpacity(
                                                      0.1)
                                              : Colors
                                                  .grey.shade100,
                                      borderRadius:
                                          BorderRadius.circular(
                                              6),
                                      border: Border.all(
                                        color: cartItem
                                                .note.isNotEmpty
                                            ? AppColors.primaryBlueColor
                                                .withOpacity(0.4)
                                            : Colors
                                                .grey.shade300,
                                      ),
                                    ),
                                    child: Icon(
                                      cartItem.note.isNotEmpty
                                          ? Icons.note_alt
                                          : Icons
                                              .note_alt_outlined,
                                      size: 16,
                                      color: cartItem
                                              .note.isNotEmpty
                                          ? AppColors.primaryBlueColor
                                          : Colors
                                              .grey.shade500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Row 3: Expandable note (if present)
                          if (cartItem.note.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(
                                left: width * 0.04,
                                top: height * 0.006,
                              ),
                              child: _NoteExpansionTile(
                                note: cartItem.note,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),

              SizedBox(height: height * 0.02),

              // Add Item Button - Compact Dashed Style (same as POS)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: width * 0.05),
                child: GestureDetector(
                  onTap: onAddMoreItems ??
                      () {
                        Navigator.pop(context);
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

  void _showQuantityDialog(
    BuildContext context,
    KotController controller,
    int itemId,
    dynamic item,
    double currentQuantity,
  ) {
    final TextEditingController quantityController = TextEditingController(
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
                18, FontWeight.w700, AppColors.primaryTextColor),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: item.itemName ?? 'Item',
                style: appTextStyle(
                    14, FontWeight.w600, AppColors.mediumGrey),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: quantityController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  labelText: 'Quantity',
                  hintText: 'e.g., 1.25',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: AppColors.primaryBlueColor,
                      width: 2,
                    ),
                  ),
                ),
                onSubmitted: (value) {
                  final qty = double.tryParse(value);
                  if (qty != null && qty > 0) {
                    controller.setItemQuantity(itemId, qty);
                    Navigator.pop(dialogContext);
                  } else if (qty == 0) {
                    controller.setItemQuantity(itemId, 0);
                    Navigator.pop(dialogContext);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppText(
                text: "Cancel",
                style: appTextStyle(
                    14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final qty =
                    double.tryParse(quantityController.text);
                if (qty != null && qty > 0) {
                  controller.setItemQuantity(itemId, qty);
                  Navigator.pop(dialogContext);
                } else if (qty == 0) {
                  controller.setItemQuantity(itemId, 0);
                  Navigator.pop(dialogContext);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: AppText(
                text: "Update",
                style: appTextStyle(
                    14, FontWeight.w700, AppColors.whiteColor),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showItemNoteDialog(
    BuildContext context,
    KotController controller,
    int itemId,
    String currentNote,
  ) {
    final TextEditingController noteController = TextEditingController(
      text: currentNote,
    );

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.note_alt_outlined,
                size: 22,
                color: AppColors.primaryBlueColor,
              ),
              SizedBox(width: 8),
              AppText(
                text: "Item Note",
                style: appTextStyle(
                    18, FontWeight.w700, AppColors.primaryTextColor),
              ),
            ],
          ),
          content: TextField(
            controller: noteController,
            maxLines: 3,
            minLines: 2,
            autofocus: true,
            style: appTextStyle(
              14,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
            decoration: InputDecoration(
              hintText: 'e.g., No sugar, Extra spicy...',
              hintStyle: appTextStyle(
                14,
                FontWeight.w400,
                AppColors.hintTextColor,
              ),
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
                borderSide: BorderSide(
                  color: AppColors.primaryBlueColor,
                  width: 1.5,
                ),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
          actions: [
            if (currentNote.isNotEmpty)
              TextButton(
                onPressed: () {
                  controller.updateItemNote(itemId, '');
                  Navigator.pop(dialogContext);
                },
                child: AppText(
                  text: "Clear",
                  style: appTextStyle(
                      14, FontWeight.w600, Colors.red.shade600),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppText(
                text: "Cancel",
                style: appTextStyle(
                    14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                controller.updateItemNote(
                    itemId, noteController.text.trim());
                Navigator.pop(dialogContext);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: AppText(
                text: "Save",
                style: appTextStyle(
                    14, FontWeight.w700, AppColors.whiteColor),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _NoteExpansionTile extends StatefulWidget {
  final String note;

  const _NoteExpansionTile({required this.note});

  @override
  State<_NoteExpansionTile> createState() => _NoteExpansionTileState();
}

class _NoteExpansionTileState extends State<_NoteExpansionTile>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.06),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: AppColors.primaryBlueColor.withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.notes_rounded,
                  size: 13,
                  color: AppColors.primaryBlueColor,
                ),
                const SizedBox(width: 6),
                AppText(
                  text: "Note",
                  style: appTextStyle(
                    11,
                    FontWeight.w600,
                    AppColors.primaryBlueColor,
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.expand_more,
                    size: 16,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.04),
              borderRadius: BorderRadius.circular(6),
            ),
            child: AppText(
              text: widget.note,
              style: appTextStyle(
                11,
                FontWeight.w500,
                AppColors.primaryBlueColor,
              ),
            ),
          ),
          crossFadeState:
              _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
      ],
    );
  }
}
