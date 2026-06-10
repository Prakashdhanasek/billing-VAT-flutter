import 'package:accounting_flutter/views/inventory_screens/opening_stock_screen/widget/opening_stock_editDialog.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';

class OpeningStockUicard extends StatelessWidget {
  final String productImage;
  final String productName;
  final String productId;
  final String currentStock;
  final String qty;
  final String price;


  const OpeningStockUicard({
    super.key,
    required this.productImage,
    required this.productName,
    required this.productId,
    required this.currentStock,
    required this.qty,
    required this.price,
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
            // Top section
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
                      productImage, // or AppAssets.dineIn if you want fixed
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
                          Expanded(
                            child: AppText(
                              text: productName,
                              style: appTextStyle(
                                16,
                                FontWeight.w600,
                                AppColors.primaryTextColor,
                              ),
                            ),
                          ),
                           PopupMenuButton(
                            color: Colors.white,
                            onSelected: (value) {
                              if (value == 'edit') {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (context) =>
                                       OpeningStockEditdialog(
                                        itemName:productName ,
                                        itemCode: productId,
                                        currentStock:currentStock,
                                        receiptQuantity: qty,
                                      ),
                                );
                              } else if (value == 'delete') {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: AppText(
                                      text: 'open stock  deleted',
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
                      SizedBox(height: height * 0.004),
                      Row(
                        children: [
                          AppText(
                            text: productId,
                            style: appTextStyle(
                              14,
                              FontWeight.w600,
                              AppColors.mediumGrey,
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
                          AppText(
                            text: "Qty $qty",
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

            SizedBox(height: height * 0.01),
            Divider(thickness: 1, color: AppColors.lightGrey),
            SizedBox(height: height * 0.01),

            // Bottom labels row (like Type / Balance)
            Row(
              children: [
                AppText(
                  text: "Current Stock",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
                const Spacer(),
                AppText(
                  text: "Price",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
              ],
            ),

            SizedBox(height: height * 0.006),

            // Bottom values row
            Row(
              children: [
                AppText(
                  text: currentStock,
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const Spacer(),
                AppText(
                  text: "₹$price",
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.green,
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
