import 'package:accounting_flutter/model/request_model/master_request_model/add_salesman_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_salesman_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/master_screens/salesman_screen/controller/salesman_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class AddSalesmanDialog extends StatefulWidget {
  final GetSalesmanResponseModel? salesman;

  const AddSalesmanDialog({super.key, this.salesman});

  @override
  State<AddSalesmanDialog> createState() => _AddSalesmanDialogState();
}

class _AddSalesmanDialogState extends State<AddSalesmanDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _salesmanIdController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _totalSalesController = TextEditingController();
  final TextEditingController _commissionController = TextEditingController();

  bool get isEditMode => widget.salesman != null;

  @override
  void initState() {
    super.initState();
    if (isEditMode) {
      _populateFields();
    }
  }

  void _populateFields() {
    final salesman = widget.salesman!;
    _nameController.text = salesman.name ?? '';
    _salesmanIdController.text = salesman.salesmanId ?? '';
    _mobileController.text = salesman.mobileNumber ?? '';
    _emailController.text = salesman.email ?? '';
    _totalSalesController.text = salesman.totalSales?.toString() ?? '';
    _commissionController.text = salesman.commission?.toString() ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _salesmanIdController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _totalSalesController.dispose();
    _commissionController.dispose();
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
        child: Padding(
          padding: EdgeInsets.only(
            left: width * 0.05,
            right: width * 0.05,
            top: height * 0.02,
            bottom: mediaQuery.viewInsets.bottom + height * 0.02,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: height * 0.01),
                  Center(
                    child: Container(
                      width: width * 0.12,
                      height: height * 0.005,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(width * 0.015),
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  Center(
                    child: AppText(
                      text: isEditMode ? 'Edit Salesman' : 'Add Salesman',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.03),
                  // Name
                  TextFormField(
                    controller: _nameController,
                    cursorColor: AppColors.primaryBlueColor,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Name',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter Salesman Name',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Name is required';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  // Salesman ID (only show in edit mode)
                  if (isEditMode) ...[
                    TextFormField(
                      controller: _salesmanIdController,
                      cursorColor: AppColors.primaryBlueColor,
                      readOnly: true,
                      decoration: InputDecoration(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Salesman ID',
                              style: appTextStyle(
                                13,
                                FontWeight.w500,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                            Text(
                              ' *',
                              style: appTextStyle(
                                13,
                                FontWeight.w500,
                                Colors.red,
                              ),
                            ),
                          ],
                        ),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        hintText: 'Salesman ID',
                        hintStyle: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                        labelStyle: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.primaryBlueColor,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: AppColors.primaryBlueColor,
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                      ),
                      style: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    SizedBox(height: height * 0.018),
                  ],
                  // Mobile Number
                  TextFormField(
                    controller: _mobileController,
                    cursorColor: AppColors.primaryBlueColor,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Mobile Number',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter 10 digits',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Mobile number is required';
                      }
                      if (value.length != 10) {
                        return 'Mobile number must be exactly 10 digits';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  // Email
                  TextFormField(
                    controller: _emailController,
                    cursorColor: AppColors.primaryBlueColor,
                    keyboardType: TextInputType.emailAddress,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Email',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Email is required';
                      }
                      final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
                      if (!emailRegex.hasMatch(value)) {
                        return 'Please enter a valid email';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  // Total Sales
                  TextFormField(
                    controller: _totalSalesController,
                    cursorColor: AppColors.primaryBlueColor,
                    keyboardType: TextInputType.number,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Total Sales',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Total Sales is required';
                      }
                      final parsedValue = int.tryParse(value);
                      if (parsedValue == null) {
                        return 'Please enter a valid number';
                      }
                      if (parsedValue < 0) {
                        return 'Total Sales cannot be negative';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  // Commission
                  TextFormField(
                    controller: _commissionController,
                    cursorColor: AppColors.primaryBlueColor,
                    keyboardType: TextInputType.number,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Commission',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Commission is required';
                      }
                      final parsedValue = int.tryParse(value);
                      if (parsedValue == null) {
                        return 'Please enter a valid number';
                      }
                      if (parsedValue < 0) {
                        return 'Commission cannot be negative';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.03),
                  // Buttons
                  SizedBox(
                    width: double.infinity,
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: AppColors.primaryBlueColor,
                              ),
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
                            onPressed: () async {
                              if (_formKey.currentState!.validate()) {
                                final salesmanData = AddSalesmanRequestModel(
                                  name: _nameController.text.trim(),
                                  salesmanId: isEditMode
                                      ? _salesmanIdController.text.trim()
                                      : null,
                                  mobileNumber: _mobileController.text.trim(),
                                  email: _emailController.text.trim(),
                                  totalSales:
                                      int.tryParse(
                                        _totalSalesController.text,
                                      ) ??
                                      0,
                                  commission:
                                      int.tryParse(
                                        _commissionController.text,
                                      ) ??
                                      0,
                                );

                                if (isEditMode) {
                                  // Update existing salesman
                                 
                                } else {
                                  // Add new salesman
                                 
                                }

                                if (mounted) {
                                  Navigator.pop(context);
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
                              text: isEditMode
                                  ? 'Update Salesman'
                                  : 'Add Salesman',
                              style: appTextStyle(
                                16,
                                FontWeight.w600,
                                Colors.white,
                              ),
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
