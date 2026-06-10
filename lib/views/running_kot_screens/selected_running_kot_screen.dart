import 'package:accounting_flutter/views/running_kot_screens/widgets/cart_items_widget.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/app_text_styles.dart';


class SelectedRunningKotScreen extends StatefulWidget {
  const SelectedRunningKotScreen({super.key});

  @override
  State<SelectedRunningKotScreen> createState() => _SelectedRunningKotScreenState();
}

class _SelectedRunningKotScreenState extends State<SelectedRunningKotScreen> {
  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    return Scaffold(
      appBar: CustomAppBar(title: "Running KOT",
      centerTitle: true,),
      bottomNavigationBar: itemTotalButton(),
      body: Padding(
        padding:   EdgeInsets.symmetric(
          vertical: height *0.02,
          horizontal: width *0.03,
        ),
        child: Column(
          children: [
RunningKotCartItemsWidget()
          ],
        ),
      ),
    );
  }

  Widget itemTotalButton() {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Container(
      width: width,
      // Remove fixed height → let content decide
      decoration: const BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey,
            offset: Offset(0, -2),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        vertical: height * 0.025, // Slightly more breathing room
        horizontal: width * 0.05,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min, // Important: only take needed height
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Items & Quantity Row
          Row(
            children: [
              AppText(
                text: "Items:",
                style: appTextStyle(15, FontWeight.w600, AppColors.primaryTextColor),
              ),
              SizedBox(width: width * 0.01),
              AppText(
                text: "02",
                style: appTextStyle(15, FontWeight.w700, AppColors.primaryTextColor),
              ),
              SizedBox(width: width * 0.04),
              SizedBox(
                height: 20,
                child: VerticalDivider(
                  color: AppColors.hintTextColor,
                  thickness: 1.2,
                ),
              ),
              SizedBox(width: width * 0.04),
              AppText(
                text: "GST",
                style: appTextStyle(15, FontWeight.w600, AppColors.primaryTextColor),
              ),
              SizedBox(width: width * 0.01),
              AppText(
                text: "33.68",
                style: appTextStyle(15, FontWeight.w700, AppColors.primaryTextColor),
              ),
              const Spacer(),
              AppText(
                text: "₹ 654/-",
                style: appTextStyle(18, FontWeight.w800, AppColors.primaryTextColor),
              ),
            ],
          ),

          SizedBox(height: height * 0.015),

          Divider(
            color: AppColors.hintTextColor.withOpacity(0.6),
            thickness: 1,
          ),

          SizedBox(height: height * 0.01),

          // Hold & Next Buttons
          Row(
            children: [
              // Hold Button
              Expanded(
                flex: 2,
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: height * 0.018),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primaryBlueColor, width: 2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: AppText(
                      text: "Close",
                      style: appTextStyle(15, FontWeight.w700, AppColors.primaryBlueColor),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Next Button
              Expanded(
                flex: 3,
                child: GestureDetector(
                  onTap: (){
                    // Navigator.push(context, MaterialPageRoute(builder: (context)=>
                    //     GenerateKotScreen()));
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: height * 0.018),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primaryBlueColor, width: 2),
                    ),
                    child: Center(
                      child: AppText(
                        text: "Finish",
                        style: appTextStyle(15, FontWeight.w700, AppColors.whiteColor),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: height * 0.015),
        ],
      ),
    );
  }
}
