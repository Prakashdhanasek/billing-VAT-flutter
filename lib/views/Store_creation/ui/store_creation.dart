import 'dart:io';

import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/Store_creation/controller/store_controller.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:accounting_flutter/widgets/CustomRequiredTextField.dart';
import 'package:accounting_flutter/widgets/CustomDropdownWidget.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/Store_creation/ui/branch_creation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class StoreCreation extends StatefulWidget {
  final String? adminId;

  const StoreCreation({super.key, this.adminId});

  @override
  State<StoreCreation> createState() => _StoreCreationState();
}

class _StoreCreationState extends State<StoreCreation> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _storeNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _gstinController = TextEditingController();

  String? _selectedBusinessType;
  final List<String> _businessTypes = [
    'Retail',
    'Wholesale',
    'Franchise',
    'E-commerce',
  ];

  File? _selectedLogo;
  final ImagePicker _imagePicker = ImagePicker();

  Future<void> _pickLogo() async {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await _imagePicker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 80,
                  );
                  if (image != null) {
                    setState(() {
                      _selectedLogo = File(image.path);
                    });
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take a Photo'),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await _imagePicker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 80,
                  );
                  if (image != null) {
                    setState(() {
                      _selectedLogo = File(image.path);
                    });
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _removeLogo() {
    setState(() {
      _selectedLogo = null;
    });
  }

  @override
  void dispose() {
    _storeNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _gstinController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone is required';
    }
    if (value.length < 10) {
      return 'Phone must be at least 10 digits';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Create Store',
        showBackButton: true,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(width * 0.05),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Store Name
                AppText(
                  text: 'Store Information',
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                SizedBox(height: height * 0.02),

                // Logo Picker
                Center(
                  child: Column(
                    children: [
                      AppText(
                        text: 'Store Logo',
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.01),
                      GestureDetector(
                        onTap: _pickLogo,
                        child: Container(
                          width: width * 0.3,
                          height: width * 0.3,
                          decoration: BoxDecoration(
                            color: AppColors.lightGrey.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.lightGrey,
                              width: 1,
                            ),
                          ),
                          child: _selectedLogo != null
                              ? Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.file(
                                        _selectedLogo!,
                                        width: width * 0.3,
                                        height: width * 0.3,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: GestureDetector(
                                        onTap: _removeLogo,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 40,
                                      color: AppColors.mediumGrey,
                                    ),
                                    SizedBox(height: height * 0.005),
                                    AppText(
                                      text: 'Add Logo',
                                      style: appTextStyle(
                                        12,
                                        FontWeight.w500,
                                        AppColors.mediumGrey,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: height * 0.02),

                CustomTextFieldWidget(
                  controller: _storeNameController,
                  labelText: 'Store Name',
                  hintText: 'Enter store name',
                  isRequired: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Store name is required';
                    }
                    return null;
                  },
                ),
                SizedBox(height: height * 0.02),

                // Business Type Dropdown
                CustomDropdownWidget<String>(
                  value: _selectedBusinessType,
                  items: _businessTypes,
                  labelText: 'Business Type',
                  hintText: 'Select business type',
                  isRequired: true,
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedBusinessType = newValue;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Business type is required';
                    }
                    return null;
                  },
                ),
                SizedBox(height: height * 0.02),

                  // GSTIN
                CustomTextFieldWidget(
                  controller: _gstinController,
                  labelText: 'GSTIN',
                  hintText: 'Enter GSTIN (Optional)',
                  isRequired: false,
                  textCapitalization: TextCapitalization.characters,
                ),
                SizedBox(height: height * 0.02),

                // Contact Information
                AppText(
                  text: 'Contact Information',
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                SizedBox(height: height * 0.02),

                // Phone
                CustomTextFieldWidget(
                  controller: _phoneController,
                  labelText: 'Phone',
                  hintText: 'Enter phone number',
                  isRequired: true,
                  keyboardType: TextInputType.phone,
                  validator: _validatePhone,
                ),
                SizedBox(height: height * 0.02),

                // Email
                CustomTextFieldWidget(
                  controller: _emailController,
                  labelText: 'Email',
                  hintText: 'Enter email address',
                  isRequired: true,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),
                SizedBox(height: height * 0.02),

                // Address Information
                AppText(
                  text: 'Address Information',
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                SizedBox(height: height * 0.02),

                // Address
                CustomTextFieldWidget(
                  controller: _addressController,
                  labelText: 'Address',
                  hintText: 'Enter street address',
                  isRequired: true,
                  maxLines: 1,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Address is required';
                    }
                    return null;
                  },
                ),
                SizedBox(height: height * 0.02),

                // City
                CustomTextFieldWidget(
                  controller: _cityController,
                  labelText: 'City',
                  hintText: 'Enter city name',
                  isRequired: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'City is required';
                    }
                    return null;
                  },
                ),
                SizedBox(height: height * 0.02),

              

                // Next Button
                Consumer<StoreController>(
                  builder: (context, provider, child) {
                    return CustomButton(
                      title: 'Next',
                      onTap: () async {
                        if (_formKey.currentState!.validate() &&
                            _selectedBusinessType != null) {
                          // Prepare store data with adminId from sign up
                          final storeData = {
                            'adminId': widget.adminId ?? '',
                            'storeName': _storeNameController.text.trim(),
                            'businessType': _selectedBusinessType,
                            'phone': _phoneController.text.trim(),
                            'email': _emailController.text.trim(),
                            'address': _addressController.text.trim(),
                            'city': _cityController.text.trim(),
                            'gstin': _gstinController.text.trim(),
                          };

                          // Call API to create store
                          final success = await provider.createStore(
                            context: context,
                            adminId: storeData['adminId'] ?? '',
                            storeName: storeData['storeName'] ?? '',
                            businessType: storeData['businessType'] ?? "",
                            phone: storeData['phone'] ?? '',
                            email: storeData['email'] ?? '',
                            address: storeData['address']?? '',
                            city: storeData['city'] ?? '',
                            gstin: storeData['gstin'],
                            logo: _selectedLogo,
                          );

                          // Navigate to branch creation screen only if API call successful
                          if (success) {
                            // Store the new storeId in SecureStorage
                            final newStoreId = provider.storeResponse?['id'];
                            if (newStoreId != null) {
                              await SecureStorage.storeStoreId(newStoreId.toString());
                            }
                            // ignore: use_build_context_synchronously
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    BranchCreation(
                                      adminId: widget.adminId ?? '',
                                      storeId: provider.storeResponse?['id'] ?? 0,
                                      storeData: storeData),
                              ),
                            );
                          }
                        } else if (_selectedBusinessType == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please select a business type'),
                            ),
                          );
                        }
                      },
                      backgroundColor: AppColors.primaryBlueColor,
                      borderRadius: 8,
                      textColor: AppColors.whiteColor,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
