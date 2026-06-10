import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/kot_screens/kot_bulk_price_updater/controller/kot_bulk_price_updater_controller.dart';
import 'package:provider/provider.dart';

class KotBulkPriceFilterDialog extends StatefulWidget {
  const KotBulkPriceFilterDialog({super.key});

  @override
  State<KotBulkPriceFilterDialog> createState() => _KotBulkPriceFilterDialogState();
}

class _KotBulkPriceFilterDialogState extends State<KotBulkPriceFilterDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _valueController = TextEditingController();

  @override
  void dispose() {
    _valueController.dispose();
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
          maxHeight: height * 0.75,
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
                      text: 'Bulk Price Update',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.025),

                  // Selected Order Type (read-only)
                  Consumer<KotBulkPriceUpdaterController>(
                    builder: (context, controller, _) {
                      final orderTypeName =
                          controller.selectedOrderType?.name ?? 'None';
                      return TextFormField(
                        initialValue: orderTypeName,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Order Type',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          labelStyle: appTextStyle(
                            13,
                            FontWeight.w500,
                            AppColors.primaryBlueColor,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                BorderSide(color: Colors.grey[300]!, width: 1),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                BorderSide(color: Colors.grey[300]!, width: 1),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                          suffixIcon: Icon(
                            Icons.lock_outline,
                            size: 18,
                            color: AppColors.mediumGrey,
                          ),
                        ),
                        style: appTextStyle(
                          13,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      );
                    },
                  ),
                  SizedBox(height: height * 0.018),

                  // Percentage input
                  TextFormField(
                    controller: _valueController,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Percentage is required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Enter a valid number';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Adjustment Percentage',
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'e.g. 10 or -5',
                      hintStyle:
                          appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      suffixText: '%',
                      suffixStyle: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            BorderSide(color: Colors.grey[300]!, width: 1),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            BorderSide(color: Colors.grey[300]!, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            BorderSide(color: AppColors.primaryBlueColor, width: 2),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.red, width: 2),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.red, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                        13, FontWeight.w500, AppColors.primaryTextColor),
                  ),
                  SizedBox(height: height * 0.008),
                  AppText(
                    text:
                        'Use positive value to increase, negative to decrease',
                    style: appTextStyle(
                      11,
                      FontWeight.w400,
                      AppColors.mediumGrey,
                    ),
                  ),

                  SizedBox(height: height * 0.025),

                  // Buttons
                  SizedBox(
                    width: double.infinity,
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              side:
                                  BorderSide(color: AppColors.primaryBlueColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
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
                          child: ElevatedButton(
                            onPressed: () async {
                              if (_formKey.currentState!.validate()) {
                                final value =
                                    double.parse(_valueController.text);
                                final controller =
                                    Provider.of<KotBulkPriceUpdaterController>(
                                  context,
                                  listen: false,
                                );

                                Navigator.pop(context);

                                await controller.applyBulkPercentage(
                                  value,
                                  context: context,
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlueColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: AppText(
                              text: 'Apply',
                              style: appTextStyle(
                                  16, FontWeight.w600, Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: height * 0.01),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
