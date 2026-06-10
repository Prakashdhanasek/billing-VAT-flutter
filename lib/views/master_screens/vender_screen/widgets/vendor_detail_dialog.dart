import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';

class VendorDetailDialog extends StatelessWidget {
  final String vendorCode;
  final String vendorName;
  final String vendorCompanyName;
  final String vendorNumber;
  final String emailId;
  final String address;
  final String gstNumber;
  final String openingBalance;
  final String currentBalance;
  final String creditLimit;
  final String bankName;
  final String accountNumber;
  final String ifscCode;
  final String vendorType;

  const VendorDetailDialog({
    super.key,
    required this.vendorCode,
    required this.vendorName,
    required this.vendorCompanyName,
    required this.vendorNumber,
    required this.emailId,
    required this.address,
    required this.gstNumber,
    required this.openingBalance,
    required this.currentBalance,
    required this.creditLimit,
    required this.bankName,
    required this.accountNumber,
    required this.ifscCode,
    required this.vendorType,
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
                // Header with title and close button
                 Center(
                   child: AppText(
                        text: "Vendor Detail",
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

                // Detail fields - centered container
                SizedBox(
                  width: width * 0.8,
                  child: Column(
                    children: [
                      _buildDetailRow(
                        context: context,
                        label: 'Vendor Name',
                        value:vendorCompanyName,
                        
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Vendor Code',
                        value: vendorCode,
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Contact Person Name',
                        value: vendorName,
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Number',
                        value: vendorNumber,
                      ),
                      SizedBox(height: height * 0.018),
                      _buildDetailRow(
                        context: context,
                        label: 'Email ID',
                        value: emailId,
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
