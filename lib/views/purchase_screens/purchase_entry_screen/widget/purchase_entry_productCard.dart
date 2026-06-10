import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/widgets/edit_purchase_entry_dialog.dart';
import 'package:flutter/material.dart';

class PurchaseEntryProductcard extends StatefulWidget {
  final String purchaseEntries;
  final String quantity;
  final String amount;
  final String tax;
  final String totalAmount;

  const PurchaseEntryProductcard({
    super.key,
    required this.purchaseEntries,
    required this.quantity,
    required this.amount,
    required this.tax,
    required this.totalAmount,
  });

  @override
  State<PurchaseEntryProductcard> createState() =>
      _PurchaseEntryProductcardState();
}

class _PurchaseEntryProductcardState extends State<PurchaseEntryProductcard> {
  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        height: null,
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
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: width * 0.01,
            vertical: height * 0.01,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: height * 0.01,
            children: [
              // top row (icon + details)
              Row(
                spacing: width * 0.02,
                children: [
                  Container(
                    height: height * 0.055,
                    width: width * 0.15,
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Image.asset(
                        AppAssets.purchaseEntry,
                        color: AppColors.primaryBlueColor,
                        cacheHeight: 30,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      spacing: height * 0.005,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          spacing: width * 0.02,
                          children: [
                            AppText(
                              text: widget.purchaseEntries,
                              style: appTextStyle(
                                16,
                                FontWeight.w600,
                                AppColors.primaryTextColor,
                              ),
                            ),
                            const Spacer(),
                            PopupMenuButton(
                              color: Colors.white,
                              onSelected: (value) {
                                if (value == 'edit') {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    builder: (context) =>
                                        const EditPurchaseEntryDialog(),
                                  );
                                } else if (value == 'delete') {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: AppText(
                                        text: 'Purchase entry deleted',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      backgroundColor: Colors.red,
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                }
                              },
                              itemBuilder: (BuildContext context) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.edit,
                                        color: AppColors.primaryBlueColor,
                                        size: 18,
                                      ),
                                      SizedBox(width: width * 0.03),
                                      AppText(
                                        text: 'Edit',
                                        style: appTextStyle(
                                          14,
                                          FontWeight.w500,
                                          AppColors.primaryTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                        size: 18,
                                      ),
                                      SizedBox(width: width * 0.03),
                                      AppText(
                                        text: 'Delete',
                                        style: appTextStyle(
                                          14,
                                          FontWeight.w500,
                                          Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              child: const Icon(Icons.more_vert_outlined),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Row(
                              children: [
                                AppText(
                                  text: "Qty ",
                                  style: appTextStyle(
                                    14,
                                    FontWeight.w600,
                                    AppColors.mediumGrey,
                                  ),
                                ),
                                AppText(
                                  text: widget.quantity,
                                  style: appTextStyle(
                                    14,
                                    FontWeight.w700,
                                    AppColors.mediumGrey,
                                  ),
                                ),
                              ],
                            ),
                            AppText(
                              text: " ● ",
                              style: appTextStyle(
                                16,
                                FontWeight.w700,
                                AppColors.lightGrey,
                              ),
                            ),
                            AppText(
                              text: "₹ ${widget.amount}",
                              style: appTextStyle(
                                14,
                                FontWeight.w600,
                                AppColors.mediumGrey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      
              Divider(thickness: 1, color: AppColors.lightGrey),
      
              Row(
                spacing: width * 0.01,
                children: [
                  AppText(
                    text: "Tax",
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                  const Spacer(),
                  AppText(
                    text: "Amount",
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                ],
              ),
      
              Row(
                spacing: width * 0.01,
                children: [
                  AppText(
                    text: widget.tax,
                    style: appTextStyle(
                      16,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  const Spacer(),
                  AppText(
                    text: "₹ ${widget.totalAmount}",
                    style: appTextStyle(
                      16,
                      FontWeight.w600,
                      AppColors.yellow,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
