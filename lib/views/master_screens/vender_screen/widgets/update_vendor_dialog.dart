import 'package:accounting_flutter/model/response_model/master_reponse_model/get_vender_response_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_vender_request_model.dart';
import 'package:accounting_flutter/views/master_screens/vender_screen/controller/vender_controller.dart';
import 'package:provider/provider.dart';

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}

// Custom formatter to capitalize first letter
class CapitalizeFirstLetterFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }
    final text = newValue.text;
    final capitalizedText =
        text[0].toUpperCase() + (text.length > 1 ? text.substring(1) : '');
    return newValue.copyWith(
      text: capitalizedText,
      selection: newValue.selection,
    );
  }
}

class UpdateVendorDialog extends StatefulWidget {
  final GetVenderResponseModel vendor;

  const UpdateVendorDialog({super.key, required this.vendor});

  @override
  State<UpdateVendorDialog> createState() => _UpdateVendorDialogState();
}

class _UpdateVendorDialogState extends State<UpdateVendorDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _vendorNameController;
  late TextEditingController _contactPersonController;
  late TextEditingController _mobileController;
  late TextEditingController _emailController;
  late TextEditingController _gstNumberController;

  late ValueNotifier<bool> _isLoadingNotifier;

  @override
  void initState() {
    super.initState();
    _isLoadingNotifier = ValueNotifier<bool>(false);
    _initializeControllers();
  }

  void _initializeControllers() {
    _vendorNameController = TextEditingController(
      text: widget.vendor.vendorName ?? '',
    );
    _contactPersonController = TextEditingController(
      text: widget.vendor.contactPerson ?? '',
    );
    _mobileController = TextEditingController(
      text: widget.vendor.mobileNumber ?? '',
    );
    _emailController = TextEditingController(text: widget.vendor.email ?? '');
    _gstNumberController = TextEditingController(
      text: widget.vendor.gstNumber ?? '',
    );
  }

  @override
  void dispose() {
    _vendorNameController.dispose();
    _contactPersonController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _gstNumberController.dispose();
    _isLoadingNotifier.dispose();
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
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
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
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(width * 0.015),
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  Center(
                    child: AppText(
                      text: 'Update Vendor',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.025),
                  // Vendor Name (required)
                  _buildTextField(
                    label: 'Vendor Name',
                    hint: 'Enter Vendor Name',
                    controller: _vendorNameController,
                    inputFormatters: [CapitalizeFirstLetterFormatter()],
                    isRequired: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Vendor name is required';
                      }
                      if (value.length < 2) {
                        return 'Vendor name must be at least 2 characters';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  // Contact Person (optional)
                  _buildTextField(
                    label: 'Contact Person',
                    hint: 'Enter Contact Person Name',
                    controller: _contactPersonController,
                    inputFormatters: [CapitalizeFirstLetterFormatter()],
                  ),
                  SizedBox(height: height * 0.018),
                  // Mobile Number (optional)
                  _buildTextField(
                    label: 'Mobile Number',
                    hint: 'Enter Mobile Number',
                    controller: _mobileController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 10,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        if (value.length < 10) {
                          return 'Mobile number must be 10 digits';
                        }
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  // Email (optional)
                  _buildTextField(
                    label: 'Email',
                    hint: 'Enter Email',
                    controller: _emailController,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        final emailRegex =
                            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
                        if (!emailRegex.hasMatch(value)) {
                          return 'Please enter a valid email';
                        }
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  // GST Number (optional)
                  _buildTextField(
                    label: 'GST Number',
                    hint: 'Enter GST Number',
                    controller: _gstNumberController,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[a-zA-Z0-9]'),
                      ),
                      UpperCaseTextFormatter(),
                    ],
                    maxLength: 15,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        final gstRegex = RegExp(
                          r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$',
                        );
                        if (!gstRegex.hasMatch(value)) {
                          return 'Please enter a valid GST number';
                        }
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

  Widget _buildButtons(double width) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isLoadingNotifier,
      builder: (context, isLoading, child) {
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
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (_formKey.currentState!.validate()) {
                            _isLoadingNotifier.value = true;

                            final vendorData = AddVenderRequestModel(
                              vendorName: _vendorNameController.text.trim(),
                              contactPerson:
                                  _contactPersonController.text
                                          .trim()
                                          .isNotEmpty
                                      ? _contactPersonController.text.trim()
                                      : null,
                              mobileNumber:
                                  _mobileController.text.trim().isNotEmpty
                                      ? _mobileController.text.trim()
                                      : null,
                              email: _emailController.text.trim().isNotEmpty
                                  ? _emailController.text.trim()
                                  : null,
                              gstNumber:
                                  _gstNumberController.text.trim().isNotEmpty
                                      ? _gstNumberController.text.trim()
                                      : null,
                            );

                            final controller = Provider.of<VenderController>(
                              context,
                              listen: false,
                            );

                            await controller.updateVendor(
                              context: context,
                              vendorId: widget.vendor.id?.toString() ?? '',
                              vendorData: vendorData,
                            );

                            _isLoadingNotifier.value = false;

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
                    text: 'Update Vendor',
                    style: appTextStyle(16, FontWeight.w600, Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    bool isRequired = false,
    String? Function(String?)? validator,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
  }) {
    List<TextInputFormatter>? finalFormatters = inputFormatters;

    if (keyboardType == TextInputType.number && finalFormatters == null) {
      finalFormatters = [FilteringTextInputFormatter.digitsOnly];
    }

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: readOnly,
      validator: validator,
      onChanged: onChanged,
      cursorColor: AppColors.primaryBlueColor,
      inputFormatters: finalFormatters,
      maxLength: maxLength,
      decoration: InputDecoration(
        label: isRequired
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                  Text(
                    ' *',
                    style: appTextStyle(13, FontWeight.w500, Colors.red),
                  ),
                ],
              )
            : null,
        labelText: !isRequired ? label : null,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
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
}
