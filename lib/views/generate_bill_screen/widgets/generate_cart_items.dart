import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/generate_bill_screen/model/generated_bills_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../widgets/dashed_line_widget.dart';

class GenerateCartItemsWidget extends StatelessWidget {
  final GeneratedBill bill;

  const GenerateCartItemsWidget({super.key, required this.bill});

  void _showRemoveReasonDialog(
    BuildContext context, {
    required int kotItemId,
    required double quantity,
    required bool isFullRemove,
  }) {
    final TextEditingController reasonController = TextEditingController();
    final List<String> quickReasons = [
      'Food quality issue',
      'Wrong item',
      'Customer cancelled',
      'Item not available',
      'Other',
    ];
    String? selectedReason;

    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.remove_circle_outline,
                            size: 20,
                            color: Colors.red.shade600,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            isFullRemove ? 'Remove Item' : 'Reduce Quantity',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(dialogContext),
                          child: const Icon(Icons.close, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Please provide a reason for ${isFullRemove ? 'removing this item' : 'reducing quantity'}.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: quickReasons.map((reason) {
                        final isSelected = selectedReason == reason;
                        return GestureDetector(
                          onTap: () {
                            setDialogState(() {
                              selectedReason = reason;
                              if (reason != 'Other') {
                                reasonController.text = reason;
                              } else {
                                reasonController.clear();
                              }
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryBlueColor
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(20),
                              border: isSelected
                                  ? null
                                  : Border.all(color: Colors.grey.shade300),
                            ),
                            child: Text(
                              reason,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.grey.shade700,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (selectedReason == 'Other') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: reasonController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: 'Enter reason...',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 13,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(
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
                          contentPadding: const EdgeInsets.all(12),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.grey.shade400),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              final reason = reasonController.text.trim();
                              if (reason.isEmpty) return;
                              Navigator.pop(dialogContext);
                              final controller = context.read<KotController>();
                              if (isFullRemove) {
                                controller.removeGeneratedBillItem(
                                  kotItemId,
                                  reason: reason,
                                );
                              } else {
                                controller.updateGeneratedBillItemQuantity(
                                  kotItemId,
                                  quantity,
                                  reason: reason,
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Confirm',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    final items = bill.items ?? [];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          )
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
            child: Column(
              children: [
                Row(
                  children: [
                    // Table number
                    if (bill.tableNo != null && bill.tableNo!.isNotEmpty)
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.lightGrey,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: height * 0.015,
                            horizontal: width * 0.03,
                          ),
                          child: AppText(
                            text: "Table: ${bill.tableName ?? bill.tableNo}",
                            style: appTextStyle(
                              14,
                              FontWeight.w600,
                              AppColors.mediumGrey,
                            ),
                          ),
                        ),
                      ),
                    if (bill.tableNo != null && bill.tableNo!.isNotEmpty)
                      SizedBox(width: width * 0.02),

                    // KOT No
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.lightGrey,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: height * 0.015,
                          horizontal: width * 0.03,
                        ),
                        child: AppText(
                          text: bill.kotNo ?? '-',
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            AppColors.mediumGrey,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),

                    // Order Type
                    if (bill.orderTypeName != null)
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.lightGrey,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: height * 0.015,
                            horizontal: width * 0.03,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.restaurant_outlined,
                                size: height * 0.022,
                                color: Colors.black,
                              ),
                              SizedBox(width: width * 0.01),
                              AppText(
                                text: bill.orderTypeName!,
                                style: appTextStyle(
                                  14,
                                  FontWeight.w600,
                                  AppColors.blackColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: height * 0.01),
                Row(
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
              ],
            ),
          ),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.hintTextColor,
          ),

          // Item List
          if (items.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: height * 0.04),
              child: AppText(
                text: "No items",
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.mediumGrey,
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (context, index) => Padding(
                padding: EdgeInsets.symmetric(horizontal: width * 0.04),
                child: CustomPaint(
                  size: const Size(double.infinity, 1),
                  painter: DashedLinePainter(color: Colors.grey[300]!),
                ),
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                final name = item.itemName ?? 'Unknown Item';
                final rate = item.amount ?? item.rate ?? 0.0;
                final quantity = item.quantity ?? 0.0;
                final variant = item.variantName;
                final note = item.note;
                final kotItemId = item.kotItemId;
                double buttonSize = height < 600 ? 28 : 32;

                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.04,
                    vertical: height * 0.015,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Item Number, Name & Price
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                              padding: EdgeInsets.only(left: width * 0.04),
                              child: AppText(
                                text: "₹${rate.toStringAsFixed(0)}",
                                style: appTextStyle(
                                  12,
                                  FontWeight.w600,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                            ),
                            if (variant != null && variant.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(left: width * 0.04),
                                child: AppText(
                                  text: variant,
                                  style: appTextStyle(
                                    11,
                                    FontWeight.w500,
                                    AppColors.mediumGrey,
                                  ),
                                ),
                              ),
                            if (note != null && note.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(left: width * 0.04),
                                child: AppText(
                                  text: 'Note: $note',
                                  style: appTextStyle(
                                    11,
                                    FontWeight.w400,
                                    AppColors.mediumGrey,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                                if (kotItemId != null) {
                                  if (quantity <= 1) {
                                    _showRemoveReasonDialog(
                                      context,
                                      kotItemId: kotItemId,
                                      quantity: 0,
                                      isFullRemove: true,
                                    );
                                  } else {
                                    _showRemoveReasonDialog(
                                      context,
                                      kotItemId: kotItemId,
                                      quantity: quantity - 1,
                                      isFullRemove: false,
                                    );
                                  }
                                }
                              },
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
                              onTap: () {
                                if (kotItemId != null) {
                                  final controller = context.read<KotController>();
                                  final originalQty = controller.getOriginalQuantity(kotItemId);
                                  if (quantity < originalQty) {
                                    controller
                                        .updateGeneratedBillItemQuantity(
                                          kotItemId,
                                          quantity + 1,
                                        );
                                  }
                                }
                              },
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
                                  color: (kotItemId != null && quantity < context.read<KotController>().getOriginalQuantity(kotItemId))
                                      ? Colors.blue
                                      : Colors.grey.shade400,
                                  size: buttonSize * 0.6,
                                ),
                              ),
                            ),

                            // Delete Button
                            GestureDetector(
                              onTap: () {
                                if (kotItemId != null) {
                                  _showRemoveReasonDialog(
                                    context,
                                    kotItemId: kotItemId,
                                    quantity: quantity,
                                    isFullRemove: true,
                                  );
                                }
                              },
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.red[50],
                                  borderRadius: BorderRadius.circular(6),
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
                );
              },
            ),

          SizedBox(height: height * 0.01),

          // Subtotal section
          if (items.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.04,
                vertical: height * 0.012,
              ),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: "Subtotal",
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      AppText(
                        text:
                            "₹${(bill.subtotal ?? 0.0).toStringAsFixed(2)}",
                        style: appTextStyle(
                          13,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.006),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: "Tax",
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      AppText(
                        text: "₹${(bill.tax ?? 0.0).toStringAsFixed(2)}",
                        style: appTextStyle(
                          13,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                  Divider(
                    color: AppColors.hintTextColor.withOpacity(0.4),
                    thickness: 1,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: "Total",
                        style: appTextStyle(
                          15,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text:
                            "₹${(bill.total ?? 0.0).toStringAsFixed(2)}",
                        style: appTextStyle(
                          15,
                          FontWeight.w700,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}