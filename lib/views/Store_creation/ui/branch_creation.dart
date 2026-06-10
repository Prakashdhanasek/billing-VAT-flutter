import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:accounting_flutter/widgets/CustomRequiredTextField.dart';
import 'package:accounting_flutter/widgets/CustomDropdownWidget.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/Store_creation/controller/store_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/plan_controller.dart';
import 'package:accounting_flutter/views/Store_creation/model/GetRegionalLanguage_model.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/bottom_navigation_screen.dart';

class BranchCreation extends StatefulWidget {
  final Map<String, dynamic>? storeData;
  final String adminId;
  final int storeId;

  const BranchCreation({super.key, this.storeData,required this.adminId, required this.storeId});

  @override
  State<BranchCreation> createState() => _BranchCreationState();
}

class _BranchCreationState extends State<BranchCreation> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _branchNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _pincodeController = TextEditingController();

  String? _selectedBranchType;
  String? _selectedStatus;
  String? _selectedRegionalLanguage;
  List<Map<String, dynamic>> _branches = [];
  bool _showForm = true; // Show form initially for first branch

  final List<String> _branchTypes = [
    'Retail',
    'Wholesale',
    'Franchise',
    'E-commerce',
  ];

  final List<String> _statusOptions = ['Active', 'Inactive'];

  @override
  void initState() {
    super.initState();
    // Start with empty branches list
    _branches = [];
    // Fetch regional languages
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<StoreController>(context, listen: false)
          .fetchRegionalLanguage(context: context);
    });
  }

  @override
  void dispose() {
    _branchNameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  void _clearFormFields() {
    _branchNameController.clear();
    _addressController.clear();
    _cityController.clear();
    _stateController.clear();
    _pincodeController.clear();
    setState(() {
      _selectedBranchType = null;
      _selectedStatus = null;
      _selectedRegionalLanguage = null;
      _showForm = false; // Hide form after adding
    });
  }

  void _addBranch() {
    if (_formKey.currentState!.validate() &&
        _selectedBranchType != null &&
        _selectedStatus != null) {
      final newBranch = {
        'branchName': _branchNameController.text,
        'branchType': _selectedBranchType,
        'status': _selectedStatus,
        'address': _addressController.text,
        'city': _cityController.text,
        'state': _stateController.text,
        'pincode': _pincodeController.text,
        'regionalLanguage': _selectedRegionalLanguage,
      };

      setState(() {
        _branches.add(newBranch);
      });

      _clearFormFields();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Branch added successfully')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please fill all required fields and select options')),
      );
    }
  }

  void _deleteBranch(int index) {
    setState(() {
      _branches.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Branch deleted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Create Branches',
        showBackButton: true,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(width * 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Added Branches List (show at top if any)
              if (_branches.isNotEmpty) ...[
                AppText(
                  text: 'Added Branches (${_branches.length})',
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                SizedBox(height: height * 0.02),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _branches.length,
                  itemBuilder: (context, index) {
                    final branch = _branches[index];
                    return Card(
                      color: AppColors.whiteColor,
                      elevation: 2,
                      margin: EdgeInsets.only(bottom: height * 0.015),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(width * 0.04),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        text: branch['branchName'] ?? '',
                                        style: appTextStyle(
                                          13,
                                          FontWeight.w600,
                                          AppColors.primaryTextColor,
                                        ),
                                      ),
                                      SizedBox(height: height * 0.005),
                                      AppText(
                                        text: branch['branchType'] ?? '',
                                        style: appTextStyle(
                                          11,
                                          FontWeight.w500,
                                          AppColors.mediumGrey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: width * 0.02,
                                        vertical: height * 0.005,
                                      ),
                                      decoration: BoxDecoration(
                                        color: branch['status'] == 'Active'
                                            ? AppColors.green
                                            : AppColors.redColor,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: AppText(
                                        text: branch['status'] ?? 'Active',
                                        style: appTextStyle(
                                          10,
                                          FontWeight.w500,
                                          AppColors.whiteColor,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: width * 0.02),
                                    InkWell(
                                      onTap: () => _deleteBranch(index),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: AppColors.redColor.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child:   Icon(
                                          Icons.delete_outline,
                                          color: AppColors.redColor,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: height * 0.01),
                            Row(
                              children: [
                                  Icon(Icons.location_on_outlined, size: 14, color: AppColors.mediumGrey),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: AppText(
                                    text:
                                        '${branch['address'] ?? ''}, ${branch['city'] ?? ''}, ${branch['state'] ?? ''} - ${branch['pincode'] ?? ''}',
                                    style: appTextStyle(
                                      11,
                                      FontWeight.w400,
                                      AppColors.mediumGrey,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: height * 0.02),
                Divider(color: AppColors.lightGrey),
                SizedBox(height: height * 0.02),
              ],

              // Add Branch Button (show when form is hidden and branches exist)
              if (!_showForm && _branches.isNotEmpty) ...[
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _showForm = true;
                    });
                  },
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: height * 0.02),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.primaryBlueColor, width: 1.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add, color: AppColors.primaryBlueColor, size: 20),
                        const SizedBox(width: 8),
                        AppText(
                          text: 'Add Another Branch',
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: height * 0.03),
              ],

              // Form to add new branch (show when _showForm is true)
              if (_showForm) ...[
                AppText(
                  text: _branches.isEmpty ? 'Add Branch' : 'Add Another Branch',
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                SizedBox(height: height * 0.02),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      CustomTextFieldWidget(
                        controller: _branchNameController,
                        labelText: 'Branch Name',
                        hintText: 'Enter branch name',
                        isRequired: true,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Branch name is required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: height * 0.02),
                      CustomDropdownWidget<String>(
                        value: _selectedBranchType,
                        items: _branchTypes,
                        labelText: 'Branch Type',
                        hintText: 'Select branch type',
                        isRequired: true,
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedBranchType = newValue;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Branch type is required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: height * 0.02),
                      CustomDropdownWidget<String>(
                        value: _selectedStatus,
                        items: _statusOptions,
                        labelText: 'Status',
                        hintText: 'Select status',
                        isRequired: true,
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedStatus = newValue;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Status is required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: height * 0.02),
                      CustomTextFieldWidget(
                        controller: _addressController,
                        labelText: 'Address',
                        hintText: 'Enter address',
                        isRequired: true,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Address is required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: height * 0.02),
                      CustomTextFieldWidget(
                        controller: _cityController,
                        labelText: 'City',
                        hintText: 'Enter city',
                        isRequired: true,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'City is required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: height * 0.02),
                      CustomTextFieldWidget(
                        controller: _stateController,
                        labelText: 'State',
                        hintText: 'Enter state',
                        isRequired: true,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'State is required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: height * 0.02),
                      CustomTextFieldWidget(
                        controller: _pincodeController,
                        labelText: 'Pincode',
                        hintText: 'Enter pincode',
                        isRequired: true,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Pincode is required';
                          }
                          if (value.length != 6) {
                            return 'Pincode must be 6 digits';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: height * 0.02),
                      Consumer<StoreController>(
                        builder: (context, storeController, child) {
                          final languages = storeController.getAllRegionalLanguage;
                          return CustomDropdownWidget<String>(
                            value: _selectedRegionalLanguage,
                            items: languages.map((lang) => lang.name ?? '').where((name) => name.isNotEmpty).toList(),
                            labelText: 'Regional Language',
                            hintText: 'Select regional language',
                            isRequired: false,
                            onChanged: (String? newValue) {
                              setState(() {
                                _selectedRegionalLanguage = newValue;
                              });
                            },
                          );
                        },
                      ),
                      SizedBox(height: height * 0.03),
                      Row(
                        children: [
                          if (_branches.isNotEmpty) ...[
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  _clearFormFields();
                                  setState(() {
                                    _showForm = false;
                                  });
                                },
                                child: Container(
                                  height: height * 0.06,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: AppColors.mediumGrey),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Center(
                                    child: AppText(
                                      text: 'Cancel',
                                      style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: width * 0.03),
                          ],
                          Expanded(
                            child: CustomButton(
                              title: 'Add Branch',
                              onTap: _addBranch,
                              backgroundColor: AppColors.primaryBlueColor,
                              borderRadius: 8,
                              textColor: AppColors.whiteColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: height * 0.03),
              ],

              // Complete Button (only show when branches exist)
              if (_branches.isNotEmpty)
                Consumer<StoreController>(
                  builder: (context, provider, child) {
                    return CustomButton(
                      title: 'Complete Setup',
                      onTap: () async {
                        bool success = await provider.createBranches(
                          context: context,
                          adminId: widget.adminId,
                          storeId: widget.storeId,
                          branches: _branches,
                        );

                        if (success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Store and branches created successfully')),
                          );
                          _branches.clear();
                          // Check subscription status before entering the app
                          await Provider.of<PlanController>(context, listen: false)
                              .checkSubscription(context: context);
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const BottomNavigationScreen(),
                            ),
                            (route) => false,
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(provider.errorMessage ?? 'Failed to create store')),
                          );
                        }
                      },
                      backgroundColor: AppColors.green,
                      borderRadius: 8,
                      textColor: AppColors.whiteColor,
                    );
                  },
                ),
              SizedBox(height: height * 0.03),
            ],
          ),
        ),
      ),
    );
  }
}
