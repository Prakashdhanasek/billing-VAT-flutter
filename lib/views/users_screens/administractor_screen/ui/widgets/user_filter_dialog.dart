import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class UserFilterDialog extends StatefulWidget {
  final int? selectedBranchId;
  final Function(int?) onApplyFilter;

  const UserFilterDialog({
    super.key,
    this.selectedBranchId,
    required this.onApplyFilter,
  });

  @override
  State<UserFilterDialog> createState() => _UserFilterDialogState();
}

class _UserFilterDialogState extends State<UserFilterDialog> {
  int? _selectedBranchId;

  @override
  void initState() {
    super.initState();
    _selectedBranchId = widget.selectedBranchId;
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppText(
                    text: 'Filter Users',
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

              // Branch Filter Section
              AppText(
                text: 'Filter by Branch',
                style: appTextStyle(
                  16,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              SizedBox(height: height * 0.015),

              // Branch Selection
              Consumer<BranchController>(
                builder: (context, branchController, child) {
                  if (branchController.isLoading) {
                    return Container(
                      padding: EdgeInsets.symmetric(vertical: height * 0.02),
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (branchController.branches.isEmpty) {
                    return Container(
                      padding: EdgeInsets.all(width * 0.04),
                      decoration: BoxDecoration(
                        color: AppColors.lightGrey.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: AppText(
                          text: 'No branches available',
                          style: appTextStyle(
                            14,
                            FontWeight.w500,
                            AppColors.hintTextColor,
                          ),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      // All Branches Option
                      _buildBranchOption(
                        branchName: 'All Branches',
                        branchId: null,
                        isSelected: _selectedBranchId == null,
                      ),
                      SizedBox(height: height * 0.01),

                      // Individual Branch Options
                      ...branchController.branches.map((branch) {
                        return Column(
                          children: [
                            _buildBranchOption(
                              branchName: branch.branchName ?? 'Unknown',
                              branchId: branch.id,
                              isSelected: _selectedBranchId == branch.id,
                            ),
                            SizedBox(height: height * 0.01),
                          ],
                        );
                      }).toList(),
                    ],
                  );
                },
              ),

              SizedBox(height: height * 0.02),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        widget.onApplyFilter(null);
                        Navigator.pop(context);
                      },
                      child: Container(
                        height: height * 0.06,
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.primaryBlueColor,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: AppText(
                            text: 'Clear Filter',
                            style: appTextStyle(
                              14,
                              FontWeight.bold,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: width * 0.03),
                  Expanded(
                    child: CustomButton(
                      title: 'Apply Filter',
                      textColor: AppColors.whiteColor,
                      onTap: () {
                        widget.onApplyFilter(_selectedBranchId);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: height * 0.01),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBranchOption({
    required String branchName,
    required int? branchId,
    required bool isSelected,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedBranchId = branchId;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.04,
          vertical: height * 0.015,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlueColor.withOpacity(0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: isSelected
                  ? AppColors.primaryBlueColor
                  : AppColors.hintTextColor,
              size: 20,
            ),
            SizedBox(width: width * 0.03),
            Expanded(
              child: AppText(
                text: branchName,
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  isSelected
                      ? AppColors.primaryBlueColor
                      : AppColors.primaryTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
