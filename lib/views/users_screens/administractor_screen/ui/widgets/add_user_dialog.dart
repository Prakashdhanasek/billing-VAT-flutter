import 'package:accounting_flutter/model/request_model/master_request_model/create_user_request_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/add_user_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class AddUserDialog extends StatefulWidget {
  final String userRole; // 'Admin', 'Manager', or 'Staff'

  const AddUserDialog({super.key, required this.userRole});

  @override
  State<AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<AddUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _branchIdController = TextEditingController();

  // Focus nodes for field-level validation
  late FocusNode _fullNameFocus;
  late FocusNode _phoneFocus;
  late FocusNode _emailFocus;
  late FocusNode _passwordFocus;
  late FocusNode _confirmPasswordFocus;

  // Track which fields have been touched
  final Set<String> _touchedFields = {};

  // Error message state
  String? _errorMessage;

  ValueNotifier<bool> isPasswordVisible = ValueNotifier(false);
  ValueNotifier<bool> isConfirmPasswordVisible = ValueNotifier(false);

  String? _userRole;
  int? _selectedBranchId;
  String? _userBranchName;

  @override
  void initState() {
    super.initState();
    _initializeUserData();
    _fullNameFocus = FocusNode();
    _phoneFocus = FocusNode();
    _emailFocus = FocusNode();
    _passwordFocus = FocusNode();
    _confirmPasswordFocus = FocusNode();
  }

  Future<void> _initializeUserData() async {
    _userRole = await SecureStorage.getUserRole();
    
    if (_userRole?.toLowerCase() != 'admin') {
      // For Manager/Staff, get their branch name from storage or API
      // You might need to store branchName during login
      // For now, we'll use a placeholder
      _userBranchName = "Branch Name"; // TODO: Get actual branch name
    }

    // Auto-select first branch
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
    _confirmPasswordController.dispose();
    _branchIdController.dispose();
    _fullNameFocus.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    isPasswordVisible.dispose();
    isConfirmPasswordVisible.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      // Clear previous error
      setState(() {
        _errorMessage = null;
      });

      // Create request model
      final userData = CreateStaffOrManagerRequestModel(
        fullName: _fullNameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        confirmPassword: _confirmPasswordController.text,
        role: widget.userRole,
        branchId: _selectedBranchId ?? 0,
      );

      // Call API to create user
      final addUserController = Provider.of<AddUserController>(
        context,
        listen: false,
      );
      
      final success = await addUserController.createUser(
        context: context,
        userData: userData,
      );

      // Close dialog only on success, show error otherwise
      if (success && mounted) {
        Navigator.pop(context);
        // TODO: Refresh user list in administractor_screen
      } else if (mounted) {
        // Get error message from controller
        final errorMessage = addUserController.lastErrorMessage ?? 
            "Failed to create ${widget.userRole.toLowerCase()}. Please try again.";
        setState(() {
          _errorMessage = errorMessage;
        });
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppText(
                      text: 'Add ${widget.userRole}',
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

                // Error Message Display
                if (_errorMessage != null)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.03,
                      vertical: height * 0.012,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      border: Border.all(color: Colors.red.shade300, width: 1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Colors.red.shade600,
                          size: 20,
                        ),
                        SizedBox(width: width * 0.03),
                        Expanded(
                          child: AppText(
                            text: _errorMessage!,
                            style: appTextStyle(
                              12,
                              FontWeight.w500,
                              Colors.red.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_errorMessage != null) SizedBox(height: height * 0.015),

                // Full Name Field
                _buildTextField(
                  label: 'Full Name',
                  hint: 'Enter full name',
                  controller: _fullNameController,
                  focusNode: _fullNameFocus,
                  fieldName: 'fullName',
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
                  focusNode: _phoneFocus,
                  fieldName: 'phone',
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
                  focusNode: _emailFocus,
                  fieldName: 'email',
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
                    focusNode: _passwordFocus,
                    fieldName: 'password',
                    obscureText: !isPasswordVisible.value,
                    isRequired: true,
                    suffixIcon: GestureDetector(
                      onTap: () {
                        isPasswordVisible.value = !isPasswordVisible.value;
                      },
                      child: Icon(
                          isPasswordVisible.value
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: AppColors.hintTextColor,
                          size: 22,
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

                // Confirm Password Field
                ValueListenableBuilder(
                  valueListenable: isConfirmPasswordVisible,
                  builder: (context, value, child) => _buildTextField(
                    label: 'Confirm Password',
                    hint: 'Re-enter password',
                    controller: _confirmPasswordController,
                    focusNode: _confirmPasswordFocus,
                    fieldName: 'confirmPassword',
                    obscureText: !isConfirmPasswordVisible.value,
                    isRequired: true,
                    suffixIcon: GestureDetector(
                      onTap: () {
                        isConfirmPasswordVisible.value =
                            !isConfirmPasswordVisible.value;
                      },
                      child: Icon(
                          isConfirmPasswordVisible.value
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: AppColors.hintTextColor,
                          size: 22,
                        ),
                      
                    
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please confirm password';
                      }
                      if (value != _passwordController.text) {
                        return 'Passwords do not match';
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
                  title: 'Add ${widget.userRole}',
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
    required String fieldName,
    FocusNode? focusNode,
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
      focusNode: focusNode,
      onChanged: (_) {
        // Mark field as touched when user starts typing
        if (!_touchedFields.contains(fieldName)) {
          setState(() {
            _touchedFields.add(fieldName);
            _errorMessage = null; // Clear error when user starts typing
          });
        }
      },
      keyboardType: keyboardType,
      obscureText: obscureText,
      readOnly: readOnly,
      autovalidateMode: _touchedFields.contains(fieldName) 
          ? AutovalidateMode.always 
          : AutovalidateMode.disabled,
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

        // Show loading state
        if (isLoading) {
          return _buildTextField(
            label: 'Branch',
            hint: 'Loading branches...',
            controller: TextEditingController(),
            fieldName: 'branch',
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

        // Show empty state
        if (branches.isEmpty) {
          return _buildTextField(
            label: 'Branch',
            hint: 'No branches available',
            controller: TextEditingController(),
            fieldName: 'branch',
            readOnly: true,
            isRequired: true,
            validator: (value) => 'No branches available',
          );
        }

        // Show dropdown with branches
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
            hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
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
