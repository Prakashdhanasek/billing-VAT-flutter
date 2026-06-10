import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/inventory_screens/receipt_note_screen/widget/receipt_note_editDialog.dart';
import 'package:flutter/material.dart';

class ReceiptNoteProductUicard extends StatelessWidget {
  final String productImage;
  final String productName;
  final String stock;
  final String receiptQty;
  final VoidCallback? editOntap;

  const ReceiptNoteProductUicard({
    super.key,
    required this.productImage,
    required this.productName,
    required this.stock,
    required this.receiptQty,
    this.editOntap,
  });

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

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
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.01,
          vertical: height * 0.01,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row
            Row(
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
                      productImage,
                      cacheHeight: 30,
                    ),
                  ),
                ),
                SizedBox(width: width * 0.02),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text: productName,
                                style: appTextStyle(
                                  16,
                                  FontWeight.w600,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                              Row(
                                children: [
                                  //code
                                  Row(
                                    children: [
                                      AppText(
                                        text: "Stock: ",
                                        style: appTextStyle(
                                          14,
                                          FontWeight.w600,
                                          AppColors.mediumGrey,
                                        ),
                                      ),
                                      AppText(
                                        text: stock,
                                        style: appTextStyle(
                                          14,
                                          FontWeight.w700,
                                          AppColors.mediumGrey,
                                        ),
                                      ),
                                    ],
                                  ),

                                  SizedBox(width: width * 0.01),

                                  AppText(
                                    text: "●",
                                    style: appTextStyle(
                                      12,
                                      FontWeight.w700,
                                      AppColors.lightGrey,
                                    ),
                                  ),

                                  SizedBox(width: width * 0.01),

                                  AppText(
                                    text: "Receipt Qty :",
                                    style: appTextStyle(
                                      14,
                                      FontWeight.w600,
                                      AppColors.mediumGrey,
                                    ),
                                  ),
                                  AppText(
                                        text: receiptQty,
                                        style: appTextStyle(
                                          14,
                                          FontWeight.w700,
                                          AppColors.mediumGrey,
                                        ),
                                      ),
                                ],
                              ),
                            ],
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
                                       ReceiptNoteEditdialog(
                                        itemName:productName ,
                                        currentStock: stock,
                                        receiptQuantity: receiptQty,
                                      ),
                                );
                              } else if (value == 'delete') {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: AppText(
                                      text: 'Receipt Note deleted',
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
                                    Icon(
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
                            child: Icon(Icons.more_vert_outlined),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.005),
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
