import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';

class BulkPriceUpdaterUicard extends StatelessWidget {
  final String productImage;
  final String productName;
  final String productId;
  final String currentPrice;
  final String stock;
  final String change;



  const BulkPriceUpdaterUicard({
    super.key,
    required this.productImage,
    required this.productName,
    required this.productId,
    required this.currentPrice,
    required this.stock, required this.change,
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
                      height: 30,
                      width: 30,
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
                               
                              } else if (value == 'delete') {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: AppText(
                                      text: 'Bulk price Product deleted',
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
                  text: "Current Price",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
                const Spacer(),
                AppText(
                  text: "Stock",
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
                  text: currentPrice,
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const Spacer(),
                AppText(
                  text: stock,
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
              SizedBox(height: height * 0.01),

              Row(
              children: [
                AppText(
                  text: "Change",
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
                  text: change,
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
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
