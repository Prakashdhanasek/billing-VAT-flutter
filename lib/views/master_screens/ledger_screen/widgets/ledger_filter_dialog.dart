import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:provider/provider.dart';

class LedgerFilterDialog extends StatefulWidget {
  const LedgerFilterDialog({
    super.key,
  });

  @override
  State<LedgerFilterDialog> createState() => _LedgerFilterDialogState();
}

class _LedgerFilterDialogState extends State<LedgerFilterDialog> {
  String? _selectedBranch;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<BranchController>().getBranches(context: context);
      // Set first branch as default selection
      final branches = context.read<BranchController>().branches;
      if (branches.isNotEmpty && mounted) {
        setState(() {
          _selectedBranch = branches.first.branchName;
        });
      }
    });
  }

  String? _getSelectedBranchId() {
    if (_selectedBranch == null || _selectedBranch == 'All Branches') {
      return null;
    }
    final branchController = context.read<BranchController>();
    final selectedBranchData = branchController.branches.firstWhere(
      (branch) => branch.branchName == _selectedBranch,
    );
    return selectedBranchData.id?.toString();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bool isTablet = mediaQuery.size.width >= 600;
    final double width = mediaQuery.size.width;
    final double height = mediaQuery.size.height;

    if (isTablet) {
      return _buildTabletDialog(width, height);
    }
    return _buildMobileSheet(width, height, mediaQuery);
  }

  Widget _buildTabletDialog(double width, double height) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding:
          EdgeInsets.symmetric(horizontal: width * 0.25, vertical: height * 0.2),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 400),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.filter_list,
                          color: AppColors.primaryBlueColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    AppText(
                      text: 'Filter Ledgers',
                      style: appTextStyle(
                          18, FontWeight.w700, AppColors.primaryTextColor),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      color: AppColors.mediumGrey,
                    ),
                  ],
                ),
              ),
              // Fields
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                child: Consumer<BranchController>(
                  builder: (context, branchController, child) {
                    final branches = branchController.branches;
                    return _buildDropdownField(
                      label: 'Branch',
                      hint: 'Select Branch',
                      value: _selectedBranch,
                      items: branches
                          .map((b) => b.branchName ?? 'Unknown')
                          .toList(),
                      onChanged: (v) => setState(() => _selectedBranch = v),
                    );
                  },
                ),
              ),
              // Footer
              Container(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                        color: Colors.grey.withOpacity(0.2), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pop(context, {'reset': true}),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: AppColors.primaryBlueColor),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: AppText(
                          text: 'Reset',
                          style: appTextStyle(
                              15, FontWeight.w600, AppColors.primaryBlueColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(
                            context, {'branch': _getSelectedBranchId()}),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: AppText(
                          text: 'Apply',
                          style: appTextStyle(15, FontWeight.w600, Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileSheet(
      double width, double height, MediaQueryData mediaQuery) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        constraints: BoxConstraints(maxHeight: height * 0.5),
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
                      color: AppColors.mediumGrey,
                      borderRadius: BorderRadius.circular(width * 0.015),
                    ),
                  ),
                ),
                SizedBox(height: height * 0.02),
                Center(
                  child: AppText(
                    text: 'Filter Ledgers',
                    style: appTextStyle(
                        18, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                ),
                SizedBox(height: height * 0.025),
                Consumer<BranchController>(
                  builder: (context, branchController, child) {
                    final branches = branchController.branches;
                    return _buildDropdownField(
                      label: 'Branch',
                      hint: 'Select Branch',
                      value: _selectedBranch,
                      items: branches
                          .map((b) => b.branchName ?? 'Unknown')
                          .toList(),
                      onChanged: (v) => setState(() => _selectedBranch = v),
                    );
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
    );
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
                Navigator.pop(context, {
                  'branch': _getSelectedBranchId(),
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
