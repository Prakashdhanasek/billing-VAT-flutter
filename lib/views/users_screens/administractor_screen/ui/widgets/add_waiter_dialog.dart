import 'package:accounting_flutter/model/request_model/master_request_model/create_waiter_request_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/add_user_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class AddWaiterDialog extends StatefulWidget {
  const AddWaiterDialog({super.key});

  @override
  State<AddWaiterDialog> createState() => _AddWaiterDialogState();
}

class _AddWaiterDialogState extends State<AddWaiterDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  ValueNotifier<bool> isPasswordVisible = ValueNotifier(false);
  int? _selectedBranchId;

  @override
  void initState() {
    super.initState();
    _initializeBranches();
  }

  Future<void> _initializeBranches() async {
    final branchController = context.read<BranchController>();
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    if (branchController.branches.isNotEmpty && _selectedBranchId == null) {
      _selectedBranchId = branchController.branches.first.id;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    isPasswordVisible.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      final waiterData = CreateWaiterRequestModel(
        fullName: _fullNameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        phone: _phoneController.text.trim(),
        branchId: _selectedBranchId ?? 0,
      );

      final addUserController = Provider.of<AddUserController>(
        context,
        listen: false,
      );

      await addUserController.createWaiter(
        context: context,
        waiterData: waiterData,
      );

      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: width * 0.05,
            vertical: height * 0.025,
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppText(
                      text: 'Add Waiter',
                      style: appTextStyle(
                        20,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      color: AppColors.primaryTextColor,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.02),

                // Full Name Field
                _buildTextField(
                  label: 'Full Name',
                  hint: 'Enter full name',
                  controller: _fullNameController,
                  isRequired: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Full name is required';
                    }
                    if (value.length < 2) {
                      return 'Full name must be at least 2 characters';
                    }
                    return null;
                  },
                ),
                SizedBox(height: height * 0.018),

                // Phone Field
                _buildTextField(
                  label: 'Phone',
                  hint: 'Enter phone number',
                  controller: _phoneController,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  isRequired: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Phone number is required';
                    }
                    if (value.length < 10) {
                      return 'Phone number must be at least 10 digits';
                    }
                    return null;
                  },
                ),
                SizedBox(height: height * 0.018),

                // Email Field
                _buildTextField(
                  label: 'Email',
                  hint: 'Enter email address',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  isRequired: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Email is required';
                    }
                    final emailRegex = RegExp(
                      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                    );
                    if (!emailRegex.hasMatch(value)) {
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),
                SizedBox(height: height * 0.018),

                // Password Field
                ValueListenableBuilder(
                  valueListenable: isPasswordVisible,
                  builder: (context, value, child) => _buildTextField(
                    label: 'Password',
                    hint: 'Enter password',
                    controller: _passwordController,
                    obscureText: !isPasswordVisible.value,
                    isRequired: true,
                    suffixIcon: GestureDetector(
                      onTap: () {
                        isPasswordVisible.value = !isPasswordVisible.value;
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Image.asset(
                          isPasswordVisible.value
                              ? AppAssets.passwordEye
                              : AppAssets.closedEye,
                          color: AppColors.hintTextColor,
                          height: 20,
                          width: 20,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password is required';
                      }
                      final List<String> errors = [];
                      if (value.length < 6) {
                        errors.add('at least 6 characters');
                      }
                      if (!value.contains(RegExp(r'[A-Z]'))) {
                        errors.add('one uppercase letter');
                      }
                      if (!value.contains(RegExp(r'[a-z]'))) {
                        errors.add('one lowercase letter');
                      }
                      if (!value.contains(RegExp(r'[0-9]'))) {
                        errors.add('one number');
                      }
                      if (!value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
                        errors.add('one special character');
                      }
                      if (errors.isNotEmpty) {
                        return 'Password must contain ${errors.join(', ')}';
                      }
                      return null;
                    },
                  ),
                ),
                SizedBox(height: height * 0.018),

                // Branch Dropdown
                _buildBranchDropdown(),
                SizedBox(height: height * 0.03),

                // Submit Button
                CustomButton(
                  title: 'Add Waiter',
                  textColor: AppColors.whiteColor,
                  onTap: _handleSubmit,
                ),
                SizedBox(height: height * 0.01),
              ],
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
    bool obscureText = false,
    bool readOnly = false,
    bool isRequired = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
    int? maxLength,
  }) {
    List<TextInputFormatter>? inputFormatters;

    if (keyboardType == TextInputType.number) {
      inputFormatters = [FilteringTextInputFormatter.digitsOnly];
    }

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      readOnly: readOnly,
      validator: validator,
      cursorColor: AppColors.primaryBlueColor,
      inputFormatters: inputFormatters,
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
        suffixIcon: suffixIcon,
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

  Widget _buildBranchDropdown() {
    return Consumer<BranchController>(
      builder: (context, branchController, child) {
        final branches = branchController.branches;
        final isLoading = branchController.isLoading;

        if (isLoading) {
          return _buildTextField(
            label: 'Branch',
            hint: 'Loading branches...',
            controller: TextEditingController(),
            readOnly: true,
            isRequired: true,
            suffixIcon: Padding(
              padding: const EdgeInsets.all(12.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primaryBlueColor,
                ),
              ),
            ),
            validator: (value) => null,
          );
        }

        if (branches.isEmpty) {
          return _buildTextField(
            label: 'Branch',
            hint: 'No branches available',
            controller: TextEditingController(),
            readOnly: true,
            isRequired: true,
            validator: (value) => 'No branches available',
          );
        }

        return DropdownButtonFormField<int>(
          value: _selectedBranchId,
          decoration: InputDecoration(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Branch',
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
            ),
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: 'Select Branch',
            hintStyle:
                appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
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
          items: branches.map((branch) {
            return DropdownMenuItem<int>(
              value: branch.id,
              child: AppText(
                text: branch.branchName ?? 'Unknown Branch',
                style: appTextStyle(
                  13,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedBranchId = value;
            });
          },
          validator: (value) {
            if (value == null) {
              return 'Please select a branch';
            }
            return null;
          },
        );
      },
    );
  }
}
