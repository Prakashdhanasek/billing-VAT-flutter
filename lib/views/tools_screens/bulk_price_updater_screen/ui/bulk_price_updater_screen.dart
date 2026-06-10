import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/views/tools_screens/bulk_price_updater_screen/controller/bulk_price_updater_controller.dart';
import 'package:accounting_flutter/views/tools_screens/bulk_price_updater_screen/widget/bulk_price_updater_filterDialog.dart';
import 'package:accounting_flutter/views/tools_screens/bulk_price_updater_screen/widget/bulk_price_updater_uicard.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class BulkPriceUpdaterScreen extends StatefulWidget {
  const BulkPriceUpdaterScreen({super.key});

  @override
  State<BulkPriceUpdaterScreen> createState() => _BulkPriceUpdaterScreenState();
}

class _BulkPriceUpdaterScreenState extends State<BulkPriceUpdaterScreen> {
  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Bulk Price Updater",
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
                //filter box
                GestureDetector(
                  onTap: () {
                     showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => const BulkPriceUpdaterFilterdialog(),
                    );
                   
                  },
                  child: Container(
                    height: height * 0.06,
                    width: width * 0.12,
                    margin: EdgeInsets.only(left: width * 0.03),
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.03,
                      vertical: height * 0.012,
                    ),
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
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Image.asset(
                        AppAssets.filter,
                        height: height * 0.023,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Consumer<BulkPriceUpdaterController>(
                builder: (context, provider, child) {

                  return ListView.builder(
                    itemCount: provider.bulkPriceUpdaterproducts.length,
                    itemBuilder: (context, index) {

                      final product = provider.bulkPriceUpdaterproducts[index];
                      return Padding(
                        padding: EdgeInsets.only(top: height * 0.015),
                        child: BulkPriceUpdaterUicard(
                          productImage: product['productimage'],
                          productName: product['productname'],
                          productId: product['productId'], 
                          currentPrice: product['currentPrice'],
                          stock: product['stock'],
                          change: product['change'],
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
}
