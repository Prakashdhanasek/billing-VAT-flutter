import 'dart:developer';

import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/controller/purchase_entry_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/widget/PurchaseSuccessScreen.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:provider/provider.dart';

class Submitdialog extends StatefulWidget {
  final int branchId;
  final int vendorId;
  final num totalPurchaseAmount;
  final num totalPurchaseTaxAmount;
  final num totalDiscountAmount;
  final num subtotalAmount;
  final List<Map<String, dynamic>> purchaseItems;
  const Submitdialog({
    super.key,
    required this.totalPurchaseAmount,
    required this.totalPurchaseTaxAmount,
    required this.totalDiscountAmount,
    required this.subtotalAmount,
    required this.vendorId,
    required this.purchaseItems,
    required this.branchId,
  });

  @override
  State<Submitdialog> createState() => _SubmitdialogState();
}

class _SubmitdialogState extends State<Submitdialog> {
  final _formKey = GlobalKey<FormState>();
  String? selectedPaymentMethod;
  String selectedTaxType = "GST";
  String? _errorMessage;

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
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),

                      Text(
                        "₹${widget.totalPurchaseAmount.toStringAsFixed(2)}",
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
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),

                      Text(
                        "₹${widget.totalPurchaseTaxAmount.toStringAsFixed(2)}",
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
                        "Discount Amount",
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),

                      Text(
                        "-₹${widget.totalDiscountAmount.toStringAsFixed(2)}",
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
                        "Grand Total",
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),

                      Text(
                        "₹${widget.subtotalAmount.toStringAsFixed(2)}",
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: height * 0.015),

                  Divider(color: AppColors.lightGrey, thickness: 2),

                  Text(
                    "Tax Type",
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  SizedBox(height: height * 0.01),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      _buildTaxTypeRadio("GST"),
                      _buildTaxTypeRadio("IGST"),
                      _buildTaxTypeRadio("NON TAX"),
                    ],
                  ),
                  SizedBox(height: height * 0.015),

                  Text(
                    "Payment Method",
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  if (_errorMessage != null)
                    Padding(
                      padding: EdgeInsets.only(top: height * 0.008),
                      child: Text(
                        _errorMessage!,
                        style: appTextStyle(12, FontWeight.w500, Colors.red),
                      ),
                    ),
                  SizedBox(height: height * 0.015),

                  Column(
                    spacing: height * 0.02,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: width * 0.04,
                        children: [
                          paymentMethodButton(
                            title: "Cash",
                            icon: AppAssets.cashIcon,
                            isSelected: selectedPaymentMethod == "Cash",
                            onTap: () {
                              setState(() {
                                selectedPaymentMethod = "Cash";
                                _errorMessage = null;
                              });
                            },
                          ),
                          paymentMethodButton(
                            title: "Credit",
                            icon: AppAssets.cardIcon,
                            isSelected: selectedPaymentMethod == "Credit",
                            onTap: () {
                              setState(() {
                                selectedPaymentMethod = "Credit";
                                _errorMessage = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.02),
                  Divider(color: AppColors.lightGrey, thickness: 2),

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
            child: Consumer<PurchaseEntryController>(
              builder: (context, provider, child) {
                return ElevatedButton(
                  onPressed: () async {
                    // Check if payment method is selected
                    if (selectedPaymentMethod == null ||
                        selectedPaymentMethod!.isEmpty) {
                      setState(() {
                        _errorMessage =
                            'Please select a payment method to proceed.';
                      });
                      return;
                    }
                    log("branchID : ${widget.branchId}");
                    log("vendorId : ${widget.vendorId}");
                    log("invoiceDate : ${DateTime.now()}");
                    log("subTotal :${widget.totalPurchaseAmount} ");
                    log("taxAmount: ${widget.totalPurchaseTaxAmount}");
                    log("discountAmount : ${widget.totalDiscountAmount}");
                    log("grandTotal : ${widget.subtotalAmount}");
                    log("paymentType : $selectedPaymentMethod");
                    log("remarks : no");

                    final purchaseId = await provider.addPurchaseEntry(
                      context: context,
                      branchId: widget.branchId,
                      vendorId: widget.vendorId,
                      invoiceDate: DateTime.now(),
                      subTotal: widget.totalPurchaseAmount,
                      taxAmount: widget.totalPurchaseTaxAmount,
                      discountAmount: widget.totalDiscountAmount,
                      grandTotal: widget.subtotalAmount,
                      paymentType: selectedPaymentMethod ?? "Cash",
                      taxType: selectedTaxType,
                      remarks: "no",
                      purchaseItems: widget.purchaseItems,
                    );

                    // Navigate to success screen after purchase entry is added
                    if (context.mounted && purchaseId != null) {
                      if (purchaseId == -1) {
                        // Purchase was queued for sync (no internet)
                        provider.clearCart();
                        Navigator.pop(context); // Close submit dialog
                        NotifySnackBar.show(
                          'Purchase saved locally. Will sync when online.',
                          SnackBarType.Success,
                        );
                        // Go back to first route (no invoice to show)
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      } else {
                        Navigator.pop(context); // Close submit dialog
                        // Navigate to success screen with purchaseId
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                Purchasesuccessscreen(purchaseId: purchaseId),
                          ),
                        );
                      }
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
                    text: 'Add Purchase',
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

  Widget _buildTaxTypeRadio(String taxType) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: taxType,
          groupValue: selectedTaxType,
          activeColor: AppColors.primaryBlueColor,
          onChanged: (value) {
            setState(() {
              selectedTaxType = value!;
            });
          },
        ),
        AppText(
          text: taxType,
          style: appTextStyle(
            13,
            FontWeight.w500,
            selectedTaxType == taxType
                ? AppColors.primaryBlueColor
                : AppColors.primaryTextColor,
          ),
        ),
      ],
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
