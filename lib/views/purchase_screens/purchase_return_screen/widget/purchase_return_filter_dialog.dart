import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/GetAllVendors_model.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:intl/intl.dart';

class PurchaseReturnFilterDialog extends StatefulWidget {
  final List<GetAllVendor> vendors;
  final List<GetBranchResponseModel> branches;

  const PurchaseReturnFilterDialog({
    super.key,
    required this.vendors,
    required this.branches,
  });

  @override
  State<PurchaseReturnFilterDialog> createState() =>
      _PurchaseReturnFilterDialogState();
}

class _PurchaseReturnFilterDialogState
    extends State<PurchaseReturnFilterDialog> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _returnNumberController = TextEditingController();
  final TextEditingController _returnDateController = TextEditingController();

  GetAllVendor? _selectedVendor;
  GetBranchResponseModel? _selectedBranch;
  DateTime? _selectedReturnDate;

  bool get _hasActiveFilters =>
      _selectedVendor != null ||
      _selectedBranch != null ||
      _returnNumberController.text.trim().isNotEmpty ||
      _selectedReturnDate != null;

  int get _activeFilterCount => [
        _selectedVendor != null,
        _selectedBranch != null,
        _returnNumberController.text.trim().isNotEmpty,
        _selectedReturnDate != null,
      ].where((v) => v).length;

  @override
  void dispose() {
    _returnNumberController.dispose();
    _returnDateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedReturnDate ?? DateTime.now(),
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
      setState(() {
        _selectedReturnDate = picked;
        _returnDateController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  void _reset() => Navigator.pop(context, {"reset": true});

  void _apply() => Navigator.pop(context, {
        "vendorId": _selectedVendor?.id,
        "branchId": _selectedBranch?.id,
        "returnNumber": _returnNumberController.text.trim(),
        "returnDate": _selectedReturnDate,
      });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final bool isTablet = size.width >= 600;
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;

    if (isTablet) {
      return _buildTabletDialog(context, isLandscape, mediaQuery);
    }
    return _buildMobileSheet(context, size, mediaQuery);
  }

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ TABLET DIALOG â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildTabletDialog(
    BuildContext context,
    bool isLandscape,
    MediaQueryData mediaQuery,
  ) {
    final size = mediaQuery.size;
    final double maxW = isLandscape ? 580.0 : 500.0;
    final double maxH =
        isLandscape ? size.height * 0.85 : size.height * 0.78;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isLandscape ? 60 : 40,
        vertical: isLandscape ? 20 : 40,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW, maxHeight: maxH),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 30,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogHeader(context),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Form(
                    key: _formKey,
                    child: isLandscape
                        ? _buildLandscapeFields(context)
                        : _buildPortraitFields(context),
                  ),
                ),
              ),
              _buildDialogFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDialogHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.filter_list_rounded,
                color: AppColors.primaryBlueColor, size: 20),
          ),
          const SizedBox(width: 12),
          AppText(
            text: 'Advance Filter',
            style:
                appTextStyle(17, FontWeight.w700, AppColors.primaryTextColor),
          ),
          const Spacer(),
          if (_hasActiveFilters)
            Container(
              margin: const EdgeInsets.only(right: 4),
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: AppText(
                text: '$_activeFilterCount active',
                style: appTextStyle(11, FontWeight.w600, Colors.white),
              ),
            ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.close_rounded,
                color: Colors.grey.shade500, size: 22),
            splashRadius: 20,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(20)),
        border: Border(top: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Reset'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlueColor,
                side: BorderSide(
                    color: AppColors.primaryBlueColor.withOpacity(0.6)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _apply,
              icon: const Icon(Icons.check_rounded,
                  size: 16, color: Colors.white),
              label: const Text('Apply Filters'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                textStyle: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Portrait: all fields stacked
  Widget _buildPortraitFields(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _buildSectionLabel('Vendor & Branch'),
        const SizedBox(height: 10),
        _buildVendorDropdown(),
        const SizedBox(height: 14),
        _buildBranchDropdown(),
        const SizedBox(height: 20),
        _buildSectionLabel('Return Details'),
        const SizedBox(height: 10),
        _buildTextField(
          label: 'Return Number',
          hint: 'e.g. RET-2025-001',
          controller: _returnNumberController,
          prefixIcon: Icons.assignment_return_outlined,
        ),
        const SizedBox(height: 14),
        _buildDateField(context),
        const SizedBox(height: 4),
      ],
    );
  }

  // Landscape: 2-column layout
  Widget _buildLandscapeFields(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel('Vendor & Branch'),
                  const SizedBox(height: 10),
                  _buildVendorDropdown(),
                  const SizedBox(height: 14),
                  _buildBranchDropdown(),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel('Return Details'),
                  const SizedBox(height: 10),
                  _buildTextField(
                    label: 'Return Number',
                    hint: 'e.g. RET-2025-001',
                    controller: _returnNumberController,
                    prefixIcon: Icons.assignment_return_outlined,
                  ),
                  const SizedBox(height: 14),
                  _buildDateField(context),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ MOBILE BOTTOM SHEET â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildMobileSheet(
    BuildContext context,
    Size size,
    MediaQueryData mediaQuery,
  ) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: size.width,
        constraints: BoxConstraints(maxHeight: size.height * 0.75),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  Icon(Icons.filter_list_rounded,
                      color: AppColors.primaryBlueColor, size: 20),
                  const SizedBox(width: 8),
                  AppText(
                    text: 'Advance Filter',
                    style: appTextStyle(
                        16, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  const Spacer(),
                  if (_hasActiveFilters)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: AppText(
                        text: '$_activeFilterCount active',
                        style: appTextStyle(
                            11, FontWeight.w600, AppColors.primaryBlueColor),
                      ),
                    ),
                ],
              ),
            ),
            Divider(height: 20, color: Colors.grey.shade100),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  mediaQuery.viewInsets.bottom + 8,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildVendorDropdown(),
                      const SizedBox(height: 14),
                      _buildBranchDropdown(),
                      const SizedBox(height: 14),
                      _buildTextField(
                        label: 'Return Number',
                        hint: 'e.g. RET-2025-001',
                        controller: _returnNumberController,
                        prefixIcon: Icons.assignment_return_outlined,
                      ),
                      const SizedBox(height: 14),
                      _buildDateField(context),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _reset,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primaryBlueColor,
                                side: BorderSide(
                                    color: AppColors.primaryBlueColor),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Text('Reset'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: _apply,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryBlueColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Text(
                                'Apply Filters',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ SHARED FIELD BUILDERS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildSectionLabel(String text) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: AppColors.primaryBlueColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        AppText(
          text: text,
          style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      hintText: hint,
      hintStyle: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
      labelStyle:
          appTextStyle(12, FontWeight.w600, AppColors.primaryBlueColor),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 18, color: Colors.grey.shade400)
          : null,
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:
            BorderSide(color: AppColors.primaryBlueColor, width: 1.8),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      filled: true,
      fillColor: Colors.grey.shade50,
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    IconData? prefixIcon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
      decoration:
          _fieldDecoration(label: label, hint: hint, prefixIcon: prefixIcon),
    );
  }

  Widget _buildDateField(BuildContext context) {
    return TextFormField(
      controller: _returnDateController,
      readOnly: true,
      onTap: () => _selectDate(context),
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
      decoration: _fieldDecoration(
        label: 'Return Date',
        hint: 'dd/MM/yyyy',
        prefixIcon: Icons.calendar_today_outlined,
        suffixIcon: _selectedReturnDate != null
            ? IconButton(
                icon: Icon(Icons.clear_rounded,
                    size: 16, color: Colors.grey.shade400),
                onPressed: () => setState(() {
                  _selectedReturnDate = null;
                  _returnDateController.clear();
                }),
              )
            : null,
      ),
    );
  }

  Widget _buildVendorDropdown() {
    return DropdownButtonFormField<GetAllVendor>(
      value: _selectedVendor,
      dropdownColor: Colors.white,
      isExpanded: true,
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
      icon: Icon(Icons.keyboard_arrow_down_rounded,
          color: Colors.grey.shade400, size: 20),
      items: widget.vendors
          .map((vendor) => DropdownMenuItem(
                value: vendor,
                child: Text(
                  vendor.vendorName ?? 'Unknown Vendor',
                  overflow: TextOverflow.ellipsis,
                ),
              ))
          .toList(),
      onChanged: (value) => setState(() => _selectedVendor = value),
      decoration: _fieldDecoration(
        label: 'Vendor',
        hint: 'Select Vendor',
        prefixIcon: Icons.store_outlined,
      ),
    );
  }

  Widget _buildBranchDropdown() {
    return DropdownButtonFormField<GetBranchResponseModel>(
      value: _selectedBranch,
      dropdownColor: Colors.white,
      isExpanded: true,
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
      icon: Icon(Icons.keyboard_arrow_down_rounded,
          color: Colors.grey.shade400, size: 20),
      items: widget.branches
          .map((branch) => DropdownMenuItem(
                value: branch,
                child: Text(
                  branch.branchName ?? 'Unknown Branch',
                  overflow: TextOverflow.ellipsis,
                ),
              ))
          .toList(),
      onChanged: (value) => setState(() => _selectedBranch = value),
      decoration: _fieldDecoration(
        label: 'Branch',
        hint: 'Select Branch',
        prefixIcon: Icons.business_outlined,
      ),
    );
  }
}
