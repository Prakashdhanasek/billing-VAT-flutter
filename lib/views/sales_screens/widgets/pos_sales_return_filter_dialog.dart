import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/controller/sales_return_controller.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/GetAllCustomer_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:provider/provider.dart';

class PosSalesReturnFilterDialog extends StatefulWidget {
  const PosSalesReturnFilterDialog({super.key});

  @override
  State<PosSalesReturnFilterDialog> createState() =>
      _PosSalesReturnFilterDialogState();
}

class _PosSalesReturnFilterDialogState
    extends State<PosSalesReturnFilterDialog> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _fromDateController = TextEditingController();
  final TextEditingController _toDateController = TextEditingController();
  final TextEditingController _customerController = TextEditingController();

  String? _selectedRefundMethod;
  int? _selectedBranchId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BranchController>().getBranches(context: context);
      context.read<SalesReturnController>().fetchAllCustomer(context: context);
    });
  }

  @override
  void dispose() {
    _fromDateController.dispose();
    _toDateController.dispose();
    _customerController.dispose();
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
    final isTablet = mediaQuery.size.shortestSide > 600;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: isTablet ? double.infinity : width,
        constraints: BoxConstraints(
          maxHeight: isTablet ? height * 0.85 : height * 0.75,
        ),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: isTablet
              ? BorderRadius.circular(20)
              : BorderRadius.vertical(
                  top: Radius.circular(width * 0.06),
                ),
          boxShadow: isTablet
              ? null
              : [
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
                left: isTablet ? 24 : width * 0.05,
                right: isTablet ? 24 : width * 0.05,
                top: isTablet ? 24 : height * 0.02,
                bottom: mediaQuery.viewInsets.bottom + (isTablet ? 24 : height * 0.02),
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
                          color: AppColors.mediumGrey,
                          borderRadius: BorderRadius.circular(width * 0.015),
                        ),
                      ),
                    ),
                    SizedBox(height: height * 0.02),
                  ],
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
                  SizedBox(height: isTablet ? 20 : height * 0.025),
                  _buildCustomerAutocomplete(
                    label: 'Customer Name',
                    hint: 'Search customer',
                    controller: _customerController,
                  ),
                  SizedBox(height: height * 0.018),
                  _buildDateField(
                    label: 'From Date',
                    hint: 'dd/mm/yyyy',
                    controller: _fromDateController,
                    context: context,
                  ),
                  SizedBox(height: height * 0.018),
                  _buildDateField(
                    label: 'To Date',
                    hint: 'dd/mm/yyyy',
                    controller: _toDateController,
                    context: context,
                  ),
                  SizedBox(height: height * 0.018),
                  _buildBranchDropdown(context),
                  SizedBox(height: height * 0.018),
                  _buildDropdownField(
                    label: 'Refund Method',
                    hint: 'Select Refund Method',
                    value: _selectedRefundMethod,
                    items: [
                      'All Methods',
                      'CashRefund',
                      'BankTransfer',
                      'CreditNote',
                      'UpiRefund',
                    ],
                    onChanged: (value) =>
                        setState(() => _selectedRefundMethod = value),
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
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      validator: validator,
      cursorColor: AppColors.primaryBlueColor,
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

  Widget _buildCustomerAutocomplete({
    required String label,
    required String hint,
    required TextEditingController controller,
  }) {
    return Consumer<SalesReturnController>(
      builder: (context, salesReturnController, child) {
        final customers = salesReturnController.getAllCustomer;

        return Autocomplete<GetAllCustomer>(
          displayStringForOption: (c) => c.name ?? '',
          optionsBuilder: (TextEditingValue textEditingValue) {
            final query = textEditingValue.text.trim();
            if (query.isEmpty) return const Iterable<GetAllCustomer>.empty();
            final lower = query.toLowerCase();

            return customers
                .where((c) => (c.name ?? '').toLowerCase().contains(lower))
                .take(20);
          },
          onSelected: (selection) {
            final name = selection.name ?? '';
            controller.value = TextEditingValue(
              text: name.toUpperCase(),
              selection: TextSelection.collapsed(offset: name.length),
              composing: TextRange.empty,
            );
          },
          fieldViewBuilder: (context, textEditingController, focusNode, _) {
            // Keep external controller (used in Apply) in sync.
            if (textEditingController.text != controller.text) {
              textEditingController.text = controller.text;
              textEditingController.selection = controller.selection;
            }

            textEditingController.addListener(() {
              if (controller.text != textEditingController.text) {
                controller.value = textEditingController.value;
              }
            });

            return TextFormField(
              controller: textEditingController,
              focusNode: focusNode,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                TextInputFormatter.withFunction((oldValue, newValue) {
                  final upper = newValue.text.toUpperCase();
                  if (upper == newValue.text) return newValue;
                  return TextEditingValue(
                    text: upper,
                    selection: newValue.selection,
                    composing: TextRange.empty,
                  );
                }),
              ],
              cursorColor: AppColors.primaryBlueColor,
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
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon:
                            Icon(Icons.close, color: AppColors.mediumGrey, size: 18),
                        onPressed: () {
                          controller.clear();
                          textEditingController.clear();
                          FocusScope.of(context).unfocus();
                          setState(() {});
                        },
                      )
                    : null,
              ),
              style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
              onChanged: (_) => setState(() {}),
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: AppColors.lightGrey,
                    ),
                    itemBuilder: (context, index) {
                      final option = options.elementAt(index);
                      final name = option.name ?? 'N/A';
                      return ListTile(
                        dense: true,
                        tileColor: Colors.white,
                        title: AppText(
                          text: name,
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        onTap: () => onSelected(option),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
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
      cursorColor: AppColors.primaryBlueColor,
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
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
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
                FocusScope.of(context).unfocus();
                if (_formKey.currentState!.validate()) {
                  // Collect filter data
                  final filterData = {
                    'customerName': _customerController.text.trim(),
                    'fromDate': _fromDateController.text.trim(),
                    'toDate': _toDateController.text.trim(),
                    'refundMethod': _selectedRefundMethod,
                    'branchId': _selectedBranchId,
                  };
                  
                  // Return filter data to calling screen
                  Navigator.pop(context, filterData);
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

  Widget _buildBranchDropdown(BuildContext context) {
    return Consumer<BranchController>(
      builder: (context, branchController, child) {
        final branches = branchController.branches;

        // Auto-select first branch if none selected
        if (_selectedBranchId == null && branches.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _selectedBranchId = branches.first.id;
              });
            }
          });
        }
        
        return DropdownButtonFormField<int>(
          value: _selectedBranchId,
          dropdownColor: Colors.white,
          items: [
            ...branches.map(
              (branch) => DropdownMenuItem<int>(
                value: branch.id,
                child: AppText(
                  text: branch.branchName ?? 'N/A',
                  style: appTextStyle(
                    13,
                    FontWeight.w500,
                    AppColors.primaryTextColor,
                  ),
                ),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _selectedBranchId = value;
            });
          },
          decoration: InputDecoration(
            labelText: 'Branch',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: 'Select Branch',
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
      },
    );
  }
}
