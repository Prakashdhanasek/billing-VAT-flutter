import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:accounting_flutter/views/master_screens/salesman_screen/controller/salesman_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SalesmanScreens extends StatefulWidget {
  const SalesmanScreens({super.key});

  @override
  State<SalesmanScreens> createState() => _SalesmanScreensState();
}

class _SalesmanScreensState extends State<SalesmanScreens> {
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    // Fetch salesmen data when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SalesmanController>(
        context,
        listen: false,
      ).fetchAllStaff(context: context);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Salesman',
        showBackButton: true,
      
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.015,
          horizontal: width * 0.05,
        ),
        child: Column(
          spacing: height * 0.02,
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: height * 0.06,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      cursorColor: AppColors.primaryBlueColor,
                      hintText: 'Search salesman...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                      
                      },
                      onClear: () {
                       
                      },
                    ),
                  ),
                ),

               
              ],
            ),
            Expanded(
              child: Consumer<SalesmanController>(
                builder: (context, salesmanController, child) {
                  if (salesmanController.isLoading) {
                    return SizedBox.shrink();
                  }

                  if (salesmanController.getAllStaff.isEmpty) {
                    return Center(
                      child: AppText(
                        text: 'No salesmen found',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.mediumGrey,
                        ),
                      ),
                    );
                  }
                  return RefreshIndicator(
                    backgroundColor: Colors.white,
                    color: AppColors.primaryBlueColor,
                    onRefresh: () => Provider.of<SalesmanController>(
                      context,
                      listen: false,
                    ).fetchAllStaff(context: context),
                    child: ListView.builder(
                      padding: EdgeInsets.only(bottom: height * 0.1),
                      itemCount: salesmanController.getAllStaff.length,
                      itemBuilder: (context, index) {
                        final salesman =
                            salesmanController.getAllStaff[index];
                        return Padding(
                          padding: EdgeInsets.only(top: height * 0.015),
                          child: customersWidget(
                            context: context,
                            customerName: salesman.fullName ?? 'N/A',
                            customerCode: salesman.branchName ?? 'N/A',
                            email: salesman.email ?? 'N/A',
                            totalSales: "0",
                            totalCommissions:'0',
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  customersWidget({
    required context,
    required String customerName,
    required String customerCode,
    required String email,
    required String totalSales,
    required String totalCommissions,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Container(
      height: null,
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
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.02,
          vertical: height * 0.01,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: height * 0.01,
          children: [
            //dine in image
            Row(
              spacing: width * 0.02,
              children: [
                Container(
                  height: height * 0.055,
                  width: width * 0.14,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Image.asset(AppAssets.customer, width: width * 0.07),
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
                          //item code
                          AppText(
                            text: customerName.capitalizeFirst(),
                            style: appTextStyle(
                              16,
                              FontWeight.w600,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ],
                      ),
                      //item name
                      AppText(
                        text: customerCode,
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),

               ],
            ),
            //price, tax
            Row(
              spacing: width * 0.02,
              children: [
                Image.asset(AppAssets.mail, width: width * 0.045),
                AppText(
                  text: email,
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
              ],
            ),

            Divider(thickness: 1, color: AppColors.lightGrey),

            Row(
              children: [
                AppText(
                  text: "Total Sales",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                Spacer(),

                AppText(
                  text: "Total Commissions",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
            Row(
              children: [
               
                AppText(
                  text: "₹$totalSales",
                  style: appTextStyle(14, FontWeight.w600, AppColors.green),
                ),
                Spacer(),
                
                AppText(
                  text: "₹$totalCommissions",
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
    );
  }
}
