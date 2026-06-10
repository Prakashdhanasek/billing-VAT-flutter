import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/widget/purchase_order_success_screen.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:provider/provider.dart';

class PurchaseOrderSubmit extends StatefulWidget {
  final String subTotal;
  final String taxAmount;
  final String grandTotal;
  final int branchId;
  final int vendorId;
  final List<Map<String, dynamic>> purchaseOrderItems;

  const PurchaseOrderSubmit({
    super.key,
    required this.subTotal,
    required this.taxAmount,
    required this.grandTotal,
    required this.branchId,
    required this.vendorId,
    required this.purchaseOrderItems,
  });

  @override
  State<PurchaseOrderSubmit> createState() => _PurchaseOrderSubmitState();
}

class _PurchaseOrderSubmitState extends State<PurchaseOrderSubmit> {
  final _formKey = GlobalKey<FormState>();
  String? selectedPaymentMethod;

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(width * 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: width * 0.06,
              offset: const Offset(0, -4),
              spreadRadius: 0,
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Padding(
              padding: EdgeInsets.only(
                left: width * 0.05,
                right: width * 0.05,
                top: height * 0.02,
                bottom: mediaQuery.viewInsets.bottom + height * 0.02,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: height * 0.01),
                  Center(
                    child: Container(
                      width: width * 0.12,
                      height: height * 0.005,
                      decoration: BoxDecoration(
                        color: AppColors.mediumGrey,
                        borderRadius: BorderRadius.circular(width * 0.015),
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  Center(
                    child: AppText(
                      text: 'Purchase Summary',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),

                  Divider(color: AppColors.lightGrey, thickness: 2),
                  SizedBox(height: height * 0.015),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Sub Total",
                        style: appTextStyle(
                          14,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                       Text(
                        "₹${widget.subTotal}",
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),

                     
                    ],
                  ),

                  SizedBox(height: height * 0.015),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Tax Amount",
                        style: appTextStyle(
                          14,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                       Text(
                        "₹${widget.taxAmount}",
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.yellow,
                        ),
                      ),


                     
                    ],
                  ),

                  SizedBox(height: height * 0.015),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Grand Total",
                        style: appTextStyle(
                          16,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                       Text(
                        "₹${widget.grandTotal}",
                        style: appTextStyle(
                          16,
                          FontWeight.w700,
                          AppColors.green,
                        ),
                      ),
                    ],
                  ),

                 

                 
                
                 

                 

                  SizedBox(height: height * 0.025),
                  _buildButtons(width),
                  SizedBox(height: height * 0.01),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButtons(double width) {
    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.primaryBlueColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: AppText(
                text: 'Cancel',
                style: appTextStyle(
                  16,
                  FontWeight.w600,
                  AppColors.primaryBlueColor,
                ),
              ),
            ),
          ),
          SizedBox(width: width * 0.04),
          Expanded(
            child: Consumer<PurchaseOrderController>(
              builder: (context, provider, child) {

                return ElevatedButton(
                onPressed: ()  async{

                  final orderId = await provider.addPurchaseOrder(
                    context: context,
                    branchId: widget.branchId,
                    vendorId: widget.vendorId,
                    orderDate: DateTime.now(),
                    subTotal: double.tryParse(widget.subTotal) ?? 0,
                    taxAmount: double.tryParse(widget.taxAmount) ?? 0,
                    discountAmount: 0,
                    grandTotal: double.tryParse(widget.grandTotal) ?? 0,
                    remarks: "",
                    purchaseOrderItems: widget.purchaseOrderItems,
                  );
                   // Navigate to success screen after purchase order is added
                  if (context.mounted && orderId != null) {
                    Navigator.pop(context); // Close submit dialog
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PurchaseOrderSuccessScreen(
                          purchaseOrderId: orderId,
                        ),
                      ),
                    );
                  }
                  
                 
                
              
                 

                 
                 
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: AppText(
                  text: 'Purchase Order',
                  style: appTextStyle(16, FontWeight.w600, Colors.white),
                ),
              );
           
                
              },
             ),
          ),
        ],
      ),
    );
  }

  paymentMethodButton({
    required String title,
    required String icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : AppColors.hintTextColor.withOpacity(0.5),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            ColorFiltered(
              colorFilter: isSelected
                  ? ColorFilter.mode(
                      AppColors.primaryBlueColor,
                      BlendMode.srcIn,
                    )
                  : ColorFilter.mode(Colors.transparent, BlendMode.dst),
              child: Image.asset(
                icon,
                height: 20,
                width: 20,
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(width: 10),
            AppText(
              text: title,
              style: appTextStyle(
                14,
                FontWeight.w600,
                isSelected
                    ? AppColors.primaryBlueColor
                    : AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
