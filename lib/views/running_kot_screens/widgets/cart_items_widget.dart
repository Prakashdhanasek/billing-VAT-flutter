import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/select_item_screen.dart';
import 'package:flutter/material.dart';

import '../../../widgets/dashed_line_widget.dart';
import '../add_items_screen.dart';

class RunningKotCartItemsWidget extends StatefulWidget {
  const RunningKotCartItemsWidget({super.key});

  @override
  State<RunningKotCartItemsWidget> createState() => _RunningKotCartItemsWidgetState();
}

class _RunningKotCartItemsWidgetState extends State<RunningKotCartItemsWidget> {
  List<Map<String, dynamic>> cartItems = [
    {
      "id": 1,
      "name": "ROMALI PERI PERI SHWARMA ROLL",
      "price": 125.0,
      "quantity": 1,
    },
    {
      "id": 2,
      "name": "ROMALI SHAWARMA PLATE",
      "price": 145.0,
      "quantity": 2,
    },
    {
      "id": 3,
      "name": "CHICKEN 65 FULL",
      "price": 145.0,
      "quantity": 2,
    },
  ];

  void _updateQuantity(int index, int newQuantity) {
    setState(() {
      if (newQuantity > 0) {
        cartItems[index]['quantity'] = newQuantity;
      } else {
        cartItems.removeAt(index);
      }
    });
  }

  void _removeItem(int index) {
    setState(() {
      cartItems.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    double buttonSize = height < 600 ? 28 : 32;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Column(
        children: [

          // Header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.04,
              vertical: height * 0.015,
            ),
            color: AppColors.whiteColor,
            child: Column(
              children: [
                Row(
                  spacing: width * 0.02,
                  children: [
                    //table num
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.lightGrey,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding:   EdgeInsets.symmetric(
                          vertical: height * 0.015,
                          horizontal:  width * 0.03
                        ),
                        child: AppText(text: "Table: T12",
                            style: appTextStyle(14,
                                FontWeight.w600, AppColors.mediumGrey)),
                      ),
                    ),

                    //orderid
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.lightGrey,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding:   EdgeInsets.symmetric(
                            vertical: height * 0.015,
                            horizontal:  width * 0.03
                        ),
                        child: AppText(text: "#05",
                            style: appTextStyle(14,
                                FontWeight.w600, AppColors.mediumGrey)),
                      ),
                    ),
                    Spacer(),
                    //pax
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.lightGrey,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding:   EdgeInsets.symmetric(
                            vertical: height * 0.015,
                            horizontal:  width * 0.03
                        ),
                        child: Row(
                          spacing: width * 0.01,
                          children: [
                            Image.asset(AppAssets.person,
                            height: height * 0.022,
                            color: Colors.black,),

                            AppText(text: "PAX: 2",
                                style: appTextStyle(15,
                                    FontWeight.w600, AppColors.blackColor)),
                          ],
                        )
                      ),
                    )
                  ],
                ),
                SizedBox(
                  height:  height * 0.01,
                ),
                Row(
                  children: [

                    AppText(
                      text: "Description",
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    const Spacer(),
                    AppText(
                      text: "Quantity",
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
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.hintTextColor,
          ),

          // Item List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cartItems.length,
            separatorBuilder: (context, index) => Padding(
              padding: EdgeInsets.symmetric(horizontal: width * 0.04),
              child: CustomPaint(
                size: Size(double.infinity, 1),
                painter: DashedLinePainter(color: Colors.grey[300]!),
              ),
            ),
            itemBuilder: (context, index) {
              final item = cartItems[index];
              final String name = item['name'];
              final double price = item['price'];
              final int quantity = item['quantity'];

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.04,
                  vertical: height * 0.015,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Item Number & Name & Price
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: height * 0.005,
                        children: [
                          Row(
                            children: [
                              AppText(
                                text: "${index + 1}.",
                                style: appTextStyle(
                                  13,
                                  FontWeight.w600,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                              SizedBox(width: width * 0.02),
                              Expanded(
                                child: AppText(
                                  text: name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: appTextStyle(
                                    12,
                                    FontWeight.w600,
                                    AppColors.primaryTextColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: EdgeInsets.only(left: width * 0.04),
                            child: AppText(
                              text: "₹${price.toStringAsFixed(0)}",
                              style: appTextStyle(
                                12,
                                FontWeight.w600,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Quantity Controls & Delete
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          // Minus Button
                          GestureDetector(
                            onTap: () => _updateQuantity(index, quantity - 1),
                            child: Container(
                              height: buttonSize,
                              width: buttonSize,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppColors.hintTextColor,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.2),
                                    spreadRadius: 1,
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.remove,
                                color: Colors.blue,
                                size: buttonSize * 0.6,
                              ),
                            ),
                          ),

                          // Quantity Display
                          Container(
                            padding:   EdgeInsets.symmetric(horizontal: width * 0.03),
                            height: buttonSize,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.hintTextColor,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.2),
                                  spreadRadius: 1,
                                  blurRadius: 2,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Center(
                              child: AppText(
                                text: quantity.toString(),
                                style: appTextStyle(
                                  12,
                                  FontWeight.w600,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                            ),
                          ),

                          // Plus Button
                          GestureDetector(
                            onTap: () => _updateQuantity(index, quantity + 1),
                            child: Container(
                              height: buttonSize,
                              width: buttonSize,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppColors.hintTextColor,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.2),
                                    spreadRadius: 1,
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.add,
                                color: Colors.blue,
                                size: buttonSize * 0.6,
                              ),
                            ),
                          ),

                          // Delete Button
                          GestureDetector(
                            onTap: () => _removeItem(index),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.red[50],

                              borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color:  Colors.red[300]!,
                                )
                              ),
                              child: Image.asset(AppAssets.delete,
                                cacheHeight: 23,)
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          SizedBox(height: height * 0.025),

          // Add Item Button
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.05),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
               Navigator.push(context, MaterialPageRoute(
                   builder: (context) => RunningKotAddItems(),));
                },
                icon:   Icon(Icons.add, color: AppColors.primaryBlueColor, size: 22,
                    fontWeight: FontWeight.w600,),
                label: const Text(
                  "Add Item",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: height * 0.022),
                  side: const BorderSide(color: AppColors.primaryBlueColor, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: height * 0.015),
        ],
      ),
    );
  }
}