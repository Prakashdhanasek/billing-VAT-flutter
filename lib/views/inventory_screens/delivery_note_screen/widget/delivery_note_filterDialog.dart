import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';

class DeliveryNoteFilterdialog extends StatefulWidget {
  const DeliveryNoteFilterdialog({super.key});

  @override
  State<DeliveryNoteFilterdialog> createState() =>_DeliveryNoteFilterdialogState();
}

class _DeliveryNoteFilterdialogState extends State<DeliveryNoteFilterdialog> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _dnNumberController =TextEditingController();
  final TextEditingController _invoiceDateController = TextEditingController();
  final TextEditingController _reffenceController = TextEditingController();

  String? _selectedCustomer;

  @override
  void dispose() {
    _dnNumberController.dispose();
    _invoiceDateController.dispose();
    _reffenceController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primaryBlueColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.primaryTextColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      controller.text = "${picked.day}/${picked.month}/${picked.year}";
    }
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
                      text: 'Advance Filter',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.025),
                  _buildDropdownField(
                    label: 'Customer',
                    hint: 'Select Customer',
                    value: _selectedCustomer,
                    items: [
                      'Amal krishna',
                      'Arun c',
                      'Kiran k',
                      'Vimal s',
                    ],
                    onChanged: (value) =>
                        setState(() => _selectedCustomer = value),
                    validator: (value) =>
                        value == null ? 'Please select a Customer' : null,
                  ),
                  SizedBox(height: height * 0.018),
                  _buildTextField(
                    label: 'DN Number',
                    hint: 'FF-INV-2025-118',
                    controller: _dnNumberController,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'DN Number is required';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  _buildDateField(
                    label: 'Invoice Date',
                    hint: 'dd/mm/yyyy',
                    controller: _invoiceDateController,
                    context: context,
                  ),
                  SizedBox(height: height * 0.018),
                  _buildTextField(
                    label: 'Reference ',
                    hint: 'Enter Reference',
                    controller: _reffenceController,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Reference is required';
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
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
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

  Widget _buildDateField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required BuildContext context,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: () => _selectDate(context, controller),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: Icon(
          Icons.calendar_today,
          color: AppColors.primaryBlueColor,
          size: 18,
        ),
      ),
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      dropdownColor: Colors.white,
      items: items
          .map(
            (item) => DropdownMenuItem(
              value: item,
              child: AppText(
                text: item,
                style: appTextStyle(
                  13,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: onChanged as void Function(String?)?,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        filled: true,
        fillColor: Colors.white,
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
            child: ElevatedButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const AppText(
                        text: 'Filter applied successfully',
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
                text: 'Apply',
                style: appTextStyle(16, FontWeight.w600, Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
