import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';

class StockAdjustmentEditdialog extends StatefulWidget {
  final String itemName;
  final String systemStock;
  final String physicalStock;
  final String difference;
  final String reason;
  const StockAdjustmentEditdialog({
    super.key,
    required this.itemName,
    required this.systemStock,
    required this.physicalStock,
    required this.difference,
    required this.reason,
  });

  @override
  State<StockAdjustmentEditdialog> createState() =>
      _StockAdjustmentEditdialogState();
}

class _StockAdjustmentEditdialogState extends State<StockAdjustmentEditdialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _itemNameController = TextEditingController(
    text: widget.itemName,
  );
  late final TextEditingController _systemStockController =
      TextEditingController(text: widget.systemStock);
  late final TextEditingController _physicalStockController =
      TextEditingController(text: widget.physicalStock);
  late final TextEditingController _differenceController =
      TextEditingController(text: widget.difference);
  late final TextEditingController _reasonController = TextEditingController(
    text: widget.reason,
  );

  @override
  void dispose() {
    _itemNameController.dispose();
    _systemStockController.dispose();
    _physicalStockController.dispose();
    _differenceController.dispose();
    _reasonController.dispose();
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
                      text: 'Edit',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.025),
                  _buildTextField(
                    label: 'Item Name',
                    hint: 'Basmati Rice 25Kg Bag',
                    controller: _itemNameController,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Item name is required';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  _buildTextField(
                    label: 'System Stock',
                    hint: '3',
                    controller: _systemStockController,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'System Stock is required';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Please enter a valid System Stock';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  _buildTextField(
                    label: 'Physical Stock',
                    hint: '3',
                    controller: _physicalStockController,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Physical Stock is required';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Please enter a valid Physical Stock';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  _buildTextField(
                    label: 'Difference',
                    hint: '20',
                    controller: _differenceController,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Difference Quantity is required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Please enter a valid Difference Quantity';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  _buildTextField(
                    label: 'Reason',
                    hint: '20',
                    controller: _reasonController,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Reason  is required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Please enter a valid Reason';
                      }
                      return null;
                    },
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

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: readOnly,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
        labelStyle: appTextStyle(
          13,
          FontWeight.w500,
          AppColors.primaryBlueColor,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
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
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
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
            child: ElevatedButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const AppText(
                        text: 'Purchase entry updated successfully',
                        style: TextStyle(color: Colors.white),
                      ),
                      backgroundColor: AppColors.primaryBlueColor,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  Navigator.pop(context);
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
                text: 'Save',
                style: appTextStyle(16, FontWeight.w600, Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
