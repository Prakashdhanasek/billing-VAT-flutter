import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/kot_bulk_price_updater/controller/kot_bulk_price_updater_controller.dart';

class KotBulkPriceItemCard extends StatelessWidget {
  final BulkPriceItem bulkPriceItem;
  final ValueChanged<double> onPriceChanged;

  const KotBulkPriceItemCard({
    super.key,
    required this.bulkPriceItem,
    required this.onPriceChanged,
  });

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    final hasChanged = bulkPriceItem.newSalesRate != bulkPriceItem.currentSalesRate;
    final changePercent = bulkPriceItem.priceChangePercent;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
        border: hasChanged
            ? Border.all(color: AppColors.primaryBlueColor, width: 1.5)
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.03,
          vertical: height * 0.012,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top section - item name
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: bulkPriceItem.displayName,
                        style: appTextStyle(
                          15,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      SizedBox(height: height * 0.003),
                      Row(
                        children: [
                          AppText(
                            text: bulkPriceItem.item.itemCode ?? '',
                            style: appTextStyle(
                              12,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                          if (bulkPriceItem.item.categoryName != null) ...[
                            SizedBox(width: width * 0.02),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: width * 0.015,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlueColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: AppText(
                                text: bulkPriceItem.item.categoryName!,
                                style: appTextStyle(
                                  10,
                                  FontWeight.w500,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (hasChanged)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.02,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: changePercent > 0
                          ? Colors.green.withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: AppText(
                      text: '${changePercent > 0 ? '+' : ''}${changePercent.toStringAsFixed(1)}%',
                      style: appTextStyle(
                        12,
                        FontWeight.w600,
                        changePercent > 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
              ],
            ),

            SizedBox(height: height * 0.01),
            Divider(thickness: 1, color: AppColors.lightGrey),
            SizedBox(height: height * 0.008),

            // Price section
            Row(
              children: [
                // Current price
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "Current Price (Incl. Tax)",
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.004),
                      AppText(
                        text: '\u20B9${bulkPriceItem.currentSalesRate.toStringAsFixed(2)}',
                        style: appTextStyle(
                          15,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                // New price input
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "New Price (Incl. Tax)",
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.004),
                      SizedBox(
                        height: height * 0.045,
                        child: TextFormField(
                          key: ValueKey('${bulkPriceItem.item.id}_${bulkPriceItem.variant?.id}_${bulkPriceItem.currentSalesRate}'),
                          initialValue: bulkPriceItem.newSalesRate.toStringAsFixed(2),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            hasChanged ? AppColors.primaryBlueColor : AppColors.primaryTextColor,
                          ),
                          decoration: InputDecoration(
                            prefixText: '\u20B9 ',
                            prefixStyle: appTextStyle(
                              14,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: hasChanged ? AppColors.primaryBlueColor : Colors.grey[300]!,
                                width: hasChanged ? 1.5 : 1,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          onChanged: (value) {
                            final parsed = double.tryParse(value);
                            if (parsed != null) {
                              onPriceChanged(parsed);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
