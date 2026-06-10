import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';

class CustomerFilterDialog extends StatefulWidget {
  final List<Map<String, dynamic>> branches;
  final String? initialBranch;

  const CustomerFilterDialog({
    super.key,
    required this.branches,
    this.initialBranch,
  });

  @override
  State<CustomerFilterDialog> createState() => _CustomerFilterDialogState();
}

class _CustomerFilterDialogState extends State<CustomerFilterDialog> {
  String? _selectedBranch;

  @override
  void initState() {
    super.initState();
    if (widget.initialBranch != null) {
      _selectedBranch = widget.initialBranch;
    } else if (widget.branches.isNotEmpty) {
      // Auto-select first branch
      final firstBranch = widget.branches.firstWhere(
        (b) => b['id'] != 'all',
        orElse: () => widget.branches.first,
      );
      _selectedBranch = firstBranch['name']?.toString();
    }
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
                  text: 'Filter Customers',
                  style: appTextStyle(
                    18,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
              ),
              SizedBox(height: isTablet ? 20 : height * 0.025),
              _buildDropdownField(
                label: 'Branch',
                hint: 'Select Branch',
                value: _selectedBranch,
                items: [
                  'All Branches',
                  ...widget.branches
                      .where((branch) => branch['id'] != 'all')
                      .map((branch) => branch['name'].toString()),
                ],
                onChanged: (value) =>
                    setState(() => _selectedBranch = value),
              ),
              SizedBox(height: isTablet ? 20 : height * 0.025),
              _buildButtons(width),
              SizedBox(height: isTablet ? 8 : height * 0.01),
            ],
          ),
        ),
      ),
    );

    if (isTablet) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(
          horizontal: isLandscape ? width * 0.25 : width * 0.15,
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

  Widget _buildDropdownField({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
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
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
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
              onPressed: () {
                Navigator.pop(context, {'reset': true});
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.primaryBlueColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: AppText(
                text: 'Reset',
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
                // Get branch ID from selected branch name
                String? branchId;
                if (_selectedBranch != null && _selectedBranch != 'All Branches') {
                  final selectedBranchData = widget.branches.firstWhere(
                    (branch) => branch['name'].toString() == _selectedBranch,
                    orElse: () => {'id': null},
                  );
                  branchId = selectedBranchData['id']?.toString();
                }

                Navigator.pop(context, {
                  'branch': branchId,
                });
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
}
