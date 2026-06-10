import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';

class CustomerDetailDialog extends StatelessWidget {
  final String customerName;
  final String customerCode;
  final String phoneNumber;
  final String emailId;
  final String address;
  final String creditLimit;
  final String totalPurchases;
  final String gstin;

  const CustomerDetailDialog({
    super.key,
    required this.customerName,
    required this.customerCode,
    required this.phoneNumber,
    required this.emailId,
    required this.address,
    required this.creditLimit,
    required this.totalPurchases,
    required this.gstin,
  });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        constraints: BoxConstraints(maxHeight: height * 0.85),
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
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.05,
              vertical: height * 0.02,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: AppText(
                    text: "Customer Detail",
                    style: appTextStyle(
                      18,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),

                SizedBox(height: height * 0.02),

                Divider(color: AppColors.lightGrey, thickness: 1),

                SizedBox(height: height * 0.02),

                SizedBox(
                  width: width * 0.8,
                  child: Column(
                    children: [
                      _buildDetailRow(
                        context: context,
                        label: 'Name',
                        value: customerName,
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Code',
                        value: customerCode,
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Phone',
                        value: phoneNumber,
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Email ID',
                        value: emailId,
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Area', 
                        value: address,
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Credit Limit',
                        value: '₹$creditLimit',
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Total Purchases',
                        value: '₹$totalPurchases',
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'GSTIN',
                        value: gstin,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: height * 0.03),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required BuildContext context,
    required String label,
    required String value,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: label,
          style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
        ),
        SizedBox(
          width: width * 0.5,
          child: AppText(
            text: value,
            style: appTextStyle(
              14,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
            textAlign: TextAlign.right,
            maxLines: null,
            overflow: TextOverflow.visible,
          ),
        ),
      ],
    );
  }
}
