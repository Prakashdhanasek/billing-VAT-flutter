import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:provider/provider.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/controller/purchase_entry_controller.dart';

class PurchaseEntryVendorcard extends StatelessWidget {
  final int id;
  final String productImage;
  final String vendorName;
  final String invoiceNumber;
  final String date;
  final String qty;
  final String price;

  const PurchaseEntryVendorcard({
    super.key,
    required this.id,
    required this.productImage,
    required this.vendorName,
    required this.invoiceNumber,
    required this.date,
    required this.qty,
    required this.price,
  });

  Future<void> _confirmDelete(BuildContext context) async {
    final controller = context.read<PurchaseEntryController>();
    final messenger = ScaffoldMessenger.of(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AppColors.whiteColor,
          title: AppText(
            text: "Delete Purchase Entry",
            style: appTextStyle(18, FontWeight.w700, AppColors.primaryTextColor),
          ),
          content: AppText(
            text: 'Are you sure you want to delete invoice "$invoiceNumber"?',
            style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
            maxLines: null,
            overflow: TextOverflow.visible,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: AppText(
                text: "Cancel",
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: AppText(
                text: "Delete",
                style: appTextStyle(14, FontWeight.w600, Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    await controller.deletePurchaseEntry(context: context, id: id);

    if (!context.mounted) return;

    final err = controller.errorMessage;

    messenger.showSnackBar(
      SnackBar(
        content: Text(err == null ? "Purchase entry deleted" : "Delete failed: $err"),
        backgroundColor: err == null ? Colors.green : Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.01,
          vertical: height * 0.01,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ✅ TOP ROW (overflow-safe)
            Row(
              children: [
                Container(
                  height: height * 0.055,
                  width: width * 0.14,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Image.asset(
                      productImage,
                      width: 25,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                SizedBox(width: width * 0.02),

                // ✅ Takes remaining width
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ✅ Vendor row
                      Row(
                        children: [
                          Expanded(
                            child: AppText(
                              text: vendorName,
                              style: appTextStyle(
                                16,
                                FontWeight.w600,
                                AppColors.primaryTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.004),

                      // ✅ Invoice + qty row (overflow-safe)
                      Row(
                        children: [
                          Expanded(
                            child: AppText(
                              text: "Invoice No : $invoiceNumber",
                              style: appTextStyle(
                                14,
                                FontWeight.w600,
                                AppColors.mediumGrey,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: width * 0.015),
                          AppText(
                            text: "●",
                            style: appTextStyle(
                              12,
                              FontWeight.w700,
                              AppColors.lightGrey,
                            ),
                          ),
                          SizedBox(width: width * 0.015),
                          Flexible(
                            child: AppText(
                              text: qty,
                              style: appTextStyle(
                                14,
                                FontWeight.w600,
                                AppColors.mediumGrey,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ✅ NO Spacer() here
                PopupMenuButton<String>(
                  color: Colors.white,
                  onSelected: (value) {
                    if (value == 'delete') {
                      _confirmDelete(context);
                    }
                  },
                  itemBuilder: (BuildContext context) => [
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete, color: Colors.red, size: 18),
                          SizedBox(width: width * 0.03),
                          AppText(
                            text: 'Delete',
                            style: appTextStyle(14, FontWeight.w500, Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ],
                  child: const Icon(Icons.more_vert_outlined),
                ),
              ],
            ),

            SizedBox(height: height * 0.01),
            Divider(thickness: 1, color: AppColors.lightGrey),
            SizedBox(height: height * 0.01),

            Row(
              children: [
                AppText(
                  text: "Invoice Date",
                  style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
                ),
                const Spacer(),
                AppText(
                  text: "Grand Total",
                  style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
                ),
              ],
            ),

            SizedBox(height: height * 0.006),

            Row(
              children: [
                AppText(
                  text: date,
                  style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor),
                ),
                const Spacer(),
                AppText(
                  text: "₹$price",
                  style: appTextStyle(16, FontWeight.w600, AppColors.green),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
