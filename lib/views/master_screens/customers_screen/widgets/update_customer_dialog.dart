import 'package:accounting_flutter/model/request_model/master_request_model/update_customers_request_model.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/master_screens/area_screen/controller/area_controller.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customer_area_response_model.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:provider/provider.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customers_response_model.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:flutter/services.dart';

class UpdateCustomerDialog extends StatefulWidget {
  final GetCustomersResponsetModel customer;

  const UpdateCustomerDialog({super.key, required this.customer});

  @override
  State<UpdateCustomerDialog> createState() => _UpdateCustomerDialogState();
}

class _UpdateCustomerDialogState extends State<UpdateCustomerDialog> {
  late TextEditingController _nameController;
  late TextEditingController _numberController;
  late TextEditingController _emailController;
  late TextEditingController _creditLimitController;
  late TextEditingController _openingBalanceController;
  late TextEditingController _gstinController;

  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  int? _selectedAreaId;
  String? _selectedAreaName;
  String? _moduleName;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final areaController = Provider.of<AreaController>(context, listen: false);
      if (areaController.areas.isEmpty) {
        await areaController.fetchAreas(context: context);
      }
      if (mounted) {
        final customerLocation = widget.customer.location;
        final matched = customerLocation != null
            ? areaController.areas.where((a) => a.areaName == customerLocation).firstOrNull
            : null;
        setState(() {
          _selectedAreaName = customerLocation;
          _selectedAreaId = matched?.id ?? widget.customer.areaId;
        });
      }
      final moduleName = await SecureStorage.getUserModuleName();
      if (mounted) {
        setState(() {
          _moduleName = moduleName;
        });
      }
    });
  }

  void _initializeControllers() {
    _nameController = TextEditingController(text: widget.customer.name ?? '');
    _numberController = TextEditingController(
      text: widget.customer.mobileNumber ?? '',
    );
    _emailController = TextEditingController(text: widget.customer.email ?? '');
    _creditLimitController = TextEditingController(
      text: (widget.customer.creditLimit ?? 0).toString(),
    );
    _openingBalanceController = TextEditingController(
      text: (widget.customer.openingBalance ?? 0).toString(),
    );
    _gstinController = TextEditingController(
      text: widget.customer.gstin ?? '',
    );
  }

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
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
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
            autovalidateMode: AutovalidateMode.disabled,
            child: Padding(
              padding: EdgeInsets.only(
                left: width * 0.05,
                right: width * 0.05,
                top: height * 0.02,
                bottom:
                    MediaQuery.of(context).viewInsets.bottom + height * 0.02,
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
                      text: 'Update Customer',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.03),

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
                  if (_moduleName == 'Retail') ...[                    _buildAreaDropdown(),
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
                    hint: 'Enter GSTIN (e.g., 22AAAAA0000A1Z5)',
                    controller: _gstinController,
                    keyboardType: TextInputType.text,
                    maxLength: 15,
                    isRequired: false,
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
                  SizedBox(height: height * 0.018),

                  // Total Purchase
                  // _buildTextField(
                  //   label: 'Total Purchase',
                  //   hint: 'Enter Total Purchase',
                  //   controller: _totalPurchaseController,
                  //   keyboardType: TextInputType.number,
                  //   isRequired: true,
                  //   validator: (value) {
                  //     if (value == null || value.isEmpty) {
                  //       return 'Total Purchase is required';
                  //     }
                  //     return null;
                  //   },
                  // ),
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
                                    if (_formKey.currentState!.validate()) {
                                      setState(() {
                                        _isLoading = true;
                                      });

                                      final gstinValue = _gstinController.text.trim().toUpperCase();
                                      final customerData =
                                          UpdateCustomersRequestModel(
                                            name: _nameController.text.trim(),
                                            customersId: widget.customer.customersId,
                                            mobileNumber: _numberController.text
                                                .trim(),
                                            email: _emailController.text.trim(),
                                            location: _selectedAreaName,
                                            areaId: _selectedAreaId,
                                            creditLimit:
                                                num.tryParse(
                                                  _creditLimitController.text,
                                                ) ?? 0,
                                            openingBalance:
                                                num.tryParse(
                                                  _openingBalanceController.text,
                                                ) ?? 0,
                                            gstin: gstinValue.isNotEmpty ? gstinValue : null,
                                          );

                                      final controller =
                                          Provider.of<CustomerController>(
                                            context,
                                            listen: false,
                                          );

                                      await controller.updateCustomer(
                                        customerId: widget.customer.id
                                            .toString(),
                                        context: context,
                                        customerData: customerData,
                                      );

                                      setState(() {
                                        _isLoading = false;
                                      });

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
                                    text: 'Update Customer',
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

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    bool isRequired = false,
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
}
