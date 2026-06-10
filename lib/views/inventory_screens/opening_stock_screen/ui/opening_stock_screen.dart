import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/inventory_screens/opening_stock_screen/controller/opening_stock_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/opening_stock_screen/widget/opening_stock_uicard.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class OpeningStockScreen extends StatefulWidget {
  const OpeningStockScreen({super.key});

  @override
  State<OpeningStockScreen> createState() => _OpeningStockScreenState();
}

class _OpeningStockScreenState extends State<OpeningStockScreen> {
  @override
  Widget build(BuildContext context) {
     var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Opening Stock",
        actions: [Image.asset(AppAssets.export, height: height * 0.025)],
        showBackButton: true,
      ),

      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.015,
          horizontal: width * 0.05,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: height * 0.06,
                    child: SearchFieldWidget(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search Items...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        // Handle search input change
                      },
                      onClear: () {
                        // Handle clear action
                      },
                    ),
                  ),
                ),
               ],
            ),
           

           SizedBox(height: height * 0.02),
           // container box

            Row(
              spacing: width * 0.018,
              children: [
                Expanded(
                  child: overviewWidget(
                    icon: AppAssets.ledger,
                    iconSize: 17,
                    count: "4",
                    title: "Total Items",
                    countColor: AppColors.primaryTextColor,
                  ),
                ),
                Expanded(
                  child: overviewWidget(
                    icon: AppAssets.rupee,
                    iconSize: 16,
                    count: "248 Units",
                    countColor: AppColors.primaryTextColor,
                    title: "Total Units",
                  ),
                ),
              ],
            ),
           
           
            Expanded(
              child: Consumer<OpeningStockController>(
                builder: (context, provider, child) {

                  return ListView.builder(
                    itemCount: provider.openingStockProducts.length,
                    itemBuilder: (context, index) {

                      final openingStock = provider.openingStockProducts[index];
                      return Padding(
                        padding: EdgeInsets.only(top: height * 0.015),
                        child: OpeningStockUicard(
                          productImage: openingStock['productimage'],
                          productName: openingStock['productname'],
                          productId: openingStock['productId'],
                          qty: openingStock['qty'],
                          currentStock: openingStock['currentStock'],
                          price: openingStock['price'],
                          
                          ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

    overviewWidget({
    required String icon,
    required int iconSize,
    required String title,
    required String count,
    required Color countColor,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Container(
      height: height * 0.11,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(8),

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
          vertical: height * 0.02,
          horizontal: width * 0.02,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: height * 0.015,
          children: [
            Row(
              spacing: width * 0.012,
              children: [
                Image.asset(icon, cacheHeight: iconSize),
                AppText(
                  text: title,
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
            AppText(
              text: count,
              style: appTextStyle(16, FontWeight.w600, countColor),
            ),
          ],
        ),
      ),
    );
  }

  
}
