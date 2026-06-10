import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/views/master_screens/area_screen/controller/area_controller.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customer_area_response_model.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/customer_area_request_model.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:provider/provider.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_customers_request_model.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:flutter/services.dart';

class AddCustomerDialog extends StatefulWidget {
  const AddCustomerDialog({super.key});

  @override
  State<AddCustomerDialog> createState() => _AddCustomerDialogState();
}

class _AddCustomerDialogState extends State<AddCustomerDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _numberController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _creditLimitController = TextEditingController();
  final TextEditingController _openingBalanceController =
      TextEditingController();
  final TextEditingController _gstinController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  String? _selectedCategory;
  int? _selectedBranchId;
  int? _selectedAreaId;
  String? _selectedAreaName;
  String? _moduleName;

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    _emailController.dispose();
    _creditLimitController.dispose();
    _openingBalanceController.dispose();
    _gstinController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final branchController =
          Provider.of<BranchController>(context, listen: false);
      if (branchController.branches.isEmpty) {
        await branchController.getBranches(context: context);
      }
      if (branchController.branches.isNotEmpty && _selectedBranchId == null) {
        setState(() {
          _selectedBranchId = branchController.branches.first.id;
        });
      }
      final areaController =
          Provider.of<AreaController>(context, listen: false);
      if (areaController.areas.isEmpty) {
        await areaController.fetchAreas(context: context);
      }
      final moduleName = await SecureStorage.getUserModuleName();
      if (mounted) {
        setState(() {
          _moduleName = moduleName;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;
    final isTablet = mediaQuery.size.shortestSide > 600;
    final isLandscape = width > height;

    final dialogContent = Container(
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: isTablet
                ? BorderRadius.circular(20)
                : BorderRadius.vertical(
                    top: Radius.circular(width * 0.06),
                  ),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidateMode,
            child: Padding(
              padding: EdgeInsets.only(
                left: isTablet ? 24 : width * 0.05,
                right: isTablet ? 24 : width * 0.05,
                top: isTablet ? 16 : height * 0.02,
                bottom:
                    MediaQuery.of(context).viewInsets.bottom + (isTablet ? 16 : height * 0.02),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isTablet) ...[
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
                  ],
                  Center(
                    child: AppText(
                      text: 'Add Customers',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: isTablet ? 20 : height * 0.03),

                  _buildBranchDropdown(),
                  SizedBox(height: height * 0.018),

                  // Name + Number
                  if (isTablet) ...[                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'Name',
                            hint: 'Enter Name',
                            controller: _nameController,
                            isRequired: true,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Name is required';
                              }
                              if (value.length < 2) {
                                return 'Name must be at least 2 characters';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            label: 'Number',
                            hint: 'Enter Customer Number',
                            controller: _numberController,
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
                        ),
                      ],
                    ),
                    SizedBox(height: height * 0.018),
                    // Area full width
                    if (_moduleName == 'Retail') ...[                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: _buildAreaDropdown()),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _showQuickAddAreaDialog,
                            child: Container(
                              height: 48,
                              width: 48,
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlueColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.primaryBlueColor,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                Icons.add_location_alt_outlined,
                                color: AppColors.primaryBlueColor,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.018),
                    ],
                    // Email + Address
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'Email',
                            hint: 'Enter Email',
                            controller: _emailController,
                            readOnly: false,
                            isRequired: false,
                            validator: (value) {
                              if (value != null && value.isNotEmpty) {
                                final emailRegex = RegExp(
                                  r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                                );
                                if (!emailRegex.hasMatch(value)) {
                                  return 'Please enter a valid email address';
                                }
                                if (value.length > 100) {
                                  return 'Email cannot exceed 100 characters';
                                }
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            label: 'Email',
                            hint: 'Enter Email',
                            controller: _emailController,
                            readOnly: false,
                            isRequired: false,
                            validator: (value) {
                              if (value != null && value.isNotEmpty) {
                                final emailRegex = RegExp(
                                  r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[[a-zA-Z]{2,}$',
                                );
                                if (!emailRegex.hasMatch(value)) {
                                  return 'Please enter a valid email address';
                                }
                                if (value.length > 100) {
                                  return 'Email cannot exceed 100 characters';
                                }
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: height * 0.018),
                    // Credit Limit + Opening Balance
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'Credit Limit',
                            hint: 'Enter Credit Limit',
                            controller: _creditLimitController,
                            keyboardType: TextInputType.number,
                            isRequired: false,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            label: 'Opening Balance',
                            hint: 'Enter Opening Balance',
                            controller: _openingBalanceController,
                            keyboardType: TextInputType.number,
                            isRequired: false,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: height * 0.018),
                    // GSTIN full width
                    _buildTextField(
                      label: 'GSTIN',
                      hint: 'Enter GSTIN (e.g., 23NVXWE2809QDZG)',
                      controller: _gstinController,
                      keyboardType: TextInputType.text,
                      isRequired: false,
                      maxLength: 15,
                      validator: (value) {
                        if (value != null && value.isNotEmpty) {
                          final gstinRegex = RegExp(
                            r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$',
                          );
                          if (!gstinRegex.hasMatch(value.toUpperCase())) {
                            return 'Enter valid GSTIN (e.g., 22AAAAA0000A1Z5)';
                          }
                        }
                        return null;
                      },
                    ),
                  ] else ...[
                    // Name
                    _buildTextField(
                      label: 'Name',
                    hint: 'Enter Name',
                    controller: _nameController,
                    isRequired: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Name is required';
                      }
                      if (value.length < 2) {
                        return 'Name must be at least 2 characters';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),

                  // NUMBER
                  _buildTextField(
                    label: 'Number',
                    hint: 'Enter Customer Number',
                    controller: _numberController,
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

                  // Area
                  if (_moduleName == 'Retail') ...[                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: _buildAreaDropdown()),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _showQuickAddAreaDialog,
                          child: Container(
                            height: 48,
                            width: 48,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.primaryBlueColor,
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              Icons.add_location_alt_outlined,
                              color: AppColors.primaryBlueColor,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: height * 0.018),
                  ],

                  // Email
                  _buildTextField(
                    label: 'Email',
                    hint: 'Enter Email',
                    controller: _emailController,
                    readOnly: false,
                    isRequired: false,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        final emailRegex = RegExp(
                          r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                        );
                        if (!emailRegex.hasMatch(value)) {
                          return 'Please enter a valid email address';
                        }
                        if (value.length > 100) {
                          return 'Email cannot exceed 100 characters';
                        }
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),

                  // Credit Limit
                  _buildTextField(
                    label: 'Credit Limit',
                    hint: 'Enter Credit Limit',
                    controller: _creditLimitController,
                    keyboardType: TextInputType.number,
                    isRequired: false,
                  ),
                  SizedBox(height: height * 0.018),

                  // Opening Balance
                  _buildTextField(
                    label: 'Opening Balance',
                    hint: 'Enter Opening Balance',
                    controller: _openingBalanceController,
                    keyboardType: TextInputType.number,
                    isRequired: false,
                  ),
                  SizedBox(height: height * 0.018),

                  // GSTIN
                  _buildTextField(
                    label: 'GSTIN',
                    hint: 'Enter GSTIN (e.g., 23NVXWE2809QDZG)',
                    controller: _gstinController,
                    keyboardType: TextInputType.text,
                    isRequired: false,
                    maxLength: 15,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        final gstinRegex = RegExp(
                          r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$',
                        );
                        if (!gstinRegex.hasMatch(value.toUpperCase())) {
                          return 'Enter valid GSTIN (e.g., 22AAAAA0000A1Z5)';
                        }
                      }
                      return null;
                    },
                  ),
                  ],
                  SizedBox(height: height * 0.03),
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
                            onPressed: _isLoading
                                ? null
                                : () async {
                                  if (!_formKey.currentState!.validate()) {
                                    setState(() {
                                      _autovalidateMode = AutovalidateMode.onUserInteraction;
                                    });
                                    return;
                                  }
                                  if (_selectedBranchId == null) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: const Text('Please select a branch'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                        return;
                                      }
                                      setState(() {
                                        _isLoading = true;
                                      });

                                      final customerData =
                                          AddCustomersRequestModel(
                                            name: _nameController.text.trim(),
                                            mobileNumber: _numberController.text
                                                .trim(),
                                            email: _emailController.text.trim(),
                                            location: _selectedAreaName,
                                            areaId: _selectedAreaId,
                                            creditLimit:
                                                num.tryParse(
                                                  _creditLimitController.text,
                                                ) ??
                                                0,
                                            openingBalance:
                                                num.tryParse(
                                                  _openingBalanceController.text,
                                                ) ??
                                                0,
                                            gstin: _gstinController.text.trim().isNotEmpty
                                                ? _gstinController.text.trim().toUpperCase()
                                                : null,
                                            branchId: _selectedBranchId,
                                          );

                                      final controller =
                                          Provider.of<CustomerController>(
                                            context,
                                            listen: false,
                                          );

                                      await controller.addCustomer(
                                        context: context,
                                        customerData: customerData,
                                      );

                                      setState(() {
                                        _isLoading = false;
                                      });

                                  if (mounted) {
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
                            child: _isLoading
                                ? SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : AppText(
                                    text: 'Add Customer',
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
      );

    if (isTablet) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(
          horizontal: isLandscape ? width * 0.15 : width * 0.08,
          vertical: 24,
        ),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: dialogContent,
      );
    }

    return dialogContent;
  }

  void _showQuickAddAreaDialog() {
    final areaNameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.whiteColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: AppText(
            text: 'Quick Add Area',
            style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor),
          ),
          content: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: TextFormField(
              controller: areaNameController,
              autofocus: true,
              cursorColor: AppColors.primaryBlueColor,
              decoration: InputDecoration(
                labelText: 'Area Name',
                labelStyle: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: 'Enter area name',
                hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Area name is required';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppText(
                text: 'Cancel',
                style: appTextStyle(14, FontWeight.w500, AppColors.primaryBlueColor),
              ),
            ),
            Consumer<AreaController>(
              builder: (context, areaProvider, child) {
                return ElevatedButton(
                  onPressed: areaProvider.isLoading
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          await areaProvider.addArea(
                            context: context,
                            areaData: CustomerAreaRequestModel(
                              areaName: areaNameController.text.trim(),
                            ),
                          );

                          if (areaProvider.errorMessage == null) {
                            Navigator.pop(dialogContext);
                            // Auto-select the newly added area
                            final newArea = areaProvider.areas
                                .where((a) =>
                                    a.areaName?.toLowerCase() ==
                                    areaNameController.text.trim().toLowerCase())
                                .firstOrNull;
                            if (newArea != null && mounted) {
                              setState(() {
                                _selectedAreaId = newArea.id;
                                _selectedAreaName = newArea.areaName;
                              });
                            }
                          } else {
                            Navigator.pop(dialogContext);
                            NotifySnackBar.show(
                              areaProvider.errorMessage!,
                              SnackBarType.Fail,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  ),
                  child: areaProvider.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : AppText(
                          text: 'Add',
                          style: appTextStyle(14, FontWeight.w600, Colors.white),
                        ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildAreaDropdown() {
    return Consumer<AreaController>(
      builder: (context, areaController, child) {
        final areas = areaController.areas;
        final selectedItem = _selectedAreaId != null
            ? areas.where((a) => a.id == _selectedAreaId).firstOrNull
            : null;
        return DropdownSearch<CustomerAreaResponseModel>(
          selectedItem: selectedItem,
          items: (filter, infiniteScrollProps) => areas,
          compareFn: (item1, item2) => item1.id == item2.id,
          itemAsString: (area) => area.areaName ?? '',
          filterFn: (area, filter) =>
              (area.areaName ?? '').toLowerCase().contains(filter.toLowerCase()),
          onChanged: (area) {
            setState(() {
              _selectedAreaId = area?.id;
              _selectedAreaName = area?.areaName;
            });
          },
          popupProps: PopupProps.menu(
            showSearchBox: true,
            searchFieldProps: TextFieldProps(
              decoration: InputDecoration(
                hintText: 'Search area...',
                hintStyle: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                prefixIcon: Icon(Icons.search, color: AppColors.mediumGrey, size: 20),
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
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            menuProps: MenuProps(
              borderRadius: BorderRadius.circular(12),
              elevation: 4,
              backgroundColor: Colors.white,
  
            ),
            itemBuilder: (context, area, isSelected, isHighlighted) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryBlueColor.withOpacity(0.1)
                      : Colors.white,
                ),
                child: AppText(
                  text: area.areaName ?? '',
                  style: appTextStyle(
                    14,
                    FontWeight.w500,
                    isSelected
                        ? AppColors.primaryBlueColor
                        : AppColors.primaryTextColor,
                  ),
                ),
              );
            },
            constraints: const BoxConstraints(maxHeight: 300),
          ),
          decoratorProps: DropDownDecoratorProps(
            decoration: InputDecoration(
              labelText: 'Area',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: areas.isEmpty ? 'No areas available' : 'Select Area',
              hintStyle:
                  appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
              labelStyle: appTextStyle(
                  13, FontWeight.w500, AppColors.primaryBlueColor),
              prefixIcon: Icon(
                Icons.location_on_outlined,
                color: AppColors.primaryBlueColor,
                size: 20,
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
                borderSide:
                    BorderSide(color: AppColors.primaryBlueColor, width: 2),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              filled: true,
              fillColor: Colors.white,
            ),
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
    Widget? suffixIcon,
    int? maxLength,
  }) {
    List<TextInputFormatter>? inputFormatters;

    if (keyboardType == TextInputType.number) {
      inputFormatters = [FilteringTextInputFormatter.digitsOnly];
    }

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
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
        counterText: '',
        filled: true,
        fillColor: Colors.white,
      ),
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
    );
  }




  //branch dropdown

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
            readOnly: true,
            isRequired: true,
            validator: (value) => 'No branches available',
          );
        }

        // If only 1 branch, auto-select it and hide the selector
        if (branches.length == 1) {
          if (_selectedBranchId == null || _selectedBranchId != branches.first.id) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() {
                _selectedBranchId = branches.first.id;
              });
            });
          }
          return const SizedBox.shrink();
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
