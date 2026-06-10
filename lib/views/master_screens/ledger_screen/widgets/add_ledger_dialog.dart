import 'dart:developer';

import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/controller/ledger_controller.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/widgets/add_account_group_dialog.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/CustomDropdownWidget.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';




class AddLedgerDialog extends StatefulWidget {
  const AddLedgerDialog({super.key});

  @override
  State<AddLedgerDialog> createState() => _AddLedgerDialogState();
}

class _AddLedgerDialogState extends State<AddLedgerDialog> {

   int? _selectedBranchId;
   int? _selectedAccountGroupId;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _balanceController = TextEditingController();
  late TextEditingController _groupController;
  bool _isFormSubmitted = false;

  @override
  void initState() {
    super.initState();
    _groupController = TextEditingController();
     WidgetsBinding.instance.addPostFrameCallback((_) {
      final branchController =
          Provider.of<BranchController>(context, listen: false);
      branchController.getBranches(context: context);

      context.read<LedgerController>().fetchAllAccountGroup(context: context);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _groupController.dispose();
    super.dispose();
  }



  Future<void> _submit() async {
    setState(() => _isFormSubmitted = true);
    if (!_formKey.currentState!.validate()) return;

    final ledgerController =
        Provider.of<LedgerController>(context, listen: false);
    await ledgerController.createLedger(
      context: context,
      title: _nameController.text.trim(),
      accountGroupId: _selectedAccountGroupId!,
      branchId: _selectedBranchId!,
    );
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bool isTablet = mediaQuery.size.width >= 600;
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;
    final double width = mediaQuery.size.width;
    final double height = mediaQuery.size.height;

    if (isTablet) {
      return _buildTabletDialog(isLandscape, width, height);
    }
    return _buildMobileSheet(width, height, mediaQuery);
  }

  Widget _buildTabletDialog(bool isLandscape, double width, double height) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isLandscape ? width * 0.15 : width * 0.08,
        vertical: isLandscape ? height * 0.05 : height * 0.08,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isLandscape ? 720 : 520,
          maxHeight: isLandscape ? height * 0.90 : height * 0.84,
        ),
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
          child: Form(
            key: _formKey,
            autovalidateMode: _isFormSubmitted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTabletHeader(),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                    child: _buildFormFields(isLandscape, width, height),
                  ),
                ),
                _buildTabletFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabletHeader() {
    return Padding(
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
            child: Icon(Icons.book_outlined,
                color: AppColors.primaryBlueColor, size: 20),
          ),
          const SizedBox(width: 12),
          AppText(
            text: 'Add Ledger',
            style: appTextStyle(18, FontWeight.w700, AppColors.primaryTextColor),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            color: AppColors.mediumGrey,
          ),
        ],
      ),
    );
  }

  Widget _buildTabletFooter() {
    return Consumer<LedgerController>(
      builder: (context, controller, child) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          decoration: BoxDecoration(
            border: Border(
                top: BorderSide(color: Colors.grey.withOpacity(0.2), width: 1)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.primaryBlueColor),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: AppText(
                    text: 'Cancel',
                    style: appTextStyle(
                        15, FontWeight.w600, AppColors.primaryBlueColor),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: controller.isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: controller.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check, color: Colors.white, size: 18),
                  label: AppText(
                    text: 'Add Ledger',
                    style: appTextStyle(15, FontWeight.w600, Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFormFields(bool isLandscape, double width, double height) {
    final branchField = _buildBranchDropdown();
    final nameField = TextFormField(
      controller: _nameController,
      cursorColor: AppColors.primaryBlueColor,
      inputFormatters: [CapitalizeFirstLetterFormatter()],
      decoration: InputDecoration(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Name',
                style:
                    appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor)),
            Text(' *', style: appTextStyle(13, FontWeight.w500, Colors.red)),
          ],
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: 'Enter Name',
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[300]!, width: 1)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[300]!, width: 1)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: Colors.white,
      ),
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Name is required';
        return null;
      },
    );

    final accountGroupField = Consumer<LedgerController>(
      builder: (context, ledgerController, child) {
        final accountGroups = ledgerController.getAccountGroup;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CustomDropdownWidget<int>(
                value: _selectedAccountGroupId,
                items: accountGroups
                    .where((g) => g.id != null)
                    .map((g) => g.id!)
                    .toList(),
                labelText: 'Account Group',
                hintText: 'Select Account Group',
                isRequired: true,
                itemDisplayName: (id) {
                  final g = accountGroups.firstWhere((g) => g.id == id);
                  return g.groupName ?? 'Unknown Group';
                },
                onChanged: (value) =>
                    setState(() => _selectedAccountGroupId = value),
                validator: (value) =>
                    value == null ? 'Please select an account group' : null,
              ),
            ),
            GestureDetector(
              onTap: () {
                final isTablet = MediaQuery.of(context).size.width >= 600;
                if (isTablet) {
                  showDialog(
                    context: context,
                    barrierColor: Colors.black.withOpacity(0.4),
                    builder: (context) => const AddAccountGroupDialog(),
                  );
                } else {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const AddAccountGroupDialog(),
                  );
                }
              },
              child: Container(
                height: 48,
                width: 48,
                alignment: Alignment.center,
                child: Icon(Icons.edit_outlined,
                    color: AppColors.primaryBlueColor, size: 22),
              ),
            ),
          ],
        );
      },
    );

    if (isLandscape) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: branchField),
              const SizedBox(width: 16),
              Expanded(child: nameField),
            ],
          ),
          const SizedBox(height: 16),
          accountGroupField,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        branchField,
        const SizedBox(height: 16),
        nameField,
        const SizedBox(height: 16),
        accountGroupField,
      ],
    );
  }

  Widget _buildMobileSheet(
      double width, double height, MediaQueryData mediaQuery) {
    return Material(
      color: Colors.transparent,
      child: Container(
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
        child: Padding(
          padding: EdgeInsets.only(
            left: width * 0.05,
            right: width * 0.05,
            top: height * 0.02,
            bottom: mediaQuery.viewInsets.bottom + height * 0.02,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              autovalidateMode: _isFormSubmitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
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
                      text: 'Add Ledger',
                      style: appTextStyle(
                          18, FontWeight.w700, AppColors.primaryTextColor),
                    ),
                  ),
                  SizedBox(height: height * 0.03),
                  _buildBranchDropdown(),
                  SizedBox(height: height * 0.018),
                  TextFormField(
                    controller: _nameController,
                    cursorColor: AppColors.primaryBlueColor,
                    inputFormatters: [CapitalizeFirstLetterFormatter()],
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Name',
                              style: appTextStyle(13, FontWeight.w500,
                                  AppColors.primaryBlueColor)),
                          Text(' *',
                              style:
                                  appTextStyle(13, FontWeight.w500, Colors.red)),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter Name',
                      hintStyle: appTextStyle(
                          12, FontWeight.w500, AppColors.mediumGrey),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide:
                              BorderSide(color: Colors.grey[300]!, width: 1)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide:
                              BorderSide(color: Colors.grey[300]!, width: 1)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                              color: AppColors.primaryBlueColor, width: 2)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                        13, FontWeight.w500, AppColors.primaryTextColor),
                    validator: (value) {
                      if (value == null || value.isEmpty)
                        return 'Name is required';
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.018),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Consumer<LedgerController>(
                          builder: (context, ledgerController, child) {
                            final accountGroups =
                                ledgerController.getAccountGroup;
                            return CustomDropdownWidget<int>(
                              value: _selectedAccountGroupId,
                              items: accountGroups
                                  .where((g) => g.id != null)
                                  .map((g) => g.id!)
                                  .toList(),
                              labelText: 'Account Group',
                              hintText: 'Select Account Group',
                              isRequired: true,
                              itemDisplayName: (id) {
                                final g = accountGroups
                                    .firstWhere((g) => g.id == id);
                                return g.groupName ?? 'Unknown Group';
                              },
                              onChanged: (value) =>
                                  setState(() => _selectedAccountGroupId = value),
                              validator: (value) => value == null
                                  ? 'Please select an account group'
                                  : null,
                            );
                          },
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          final isTablet =
                              MediaQuery.of(context).size.width >= 600;
                          if (isTablet) {
                            showDialog(
                              context: context,
                              barrierColor: Colors.black.withOpacity(0.4),
                              builder: (context) =>
                                  const AddAccountGroupDialog(),
                            );
                          } else {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) =>
                                  const AddAccountGroupDialog(),
                            );
                          }
                        },
                        child: Container(
                          height: 48,
                          width: 48,
                          alignment: Alignment.center,
                          child: Icon(Icons.edit_outlined,
                              color: AppColors.primaryBlueColor, size: 22),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.03),
                  SizedBox(
                    width: double.infinity,
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppColors.primaryBlueColor),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: AppText(
                              text: 'Cancel',
                              style: appTextStyle(16, FontWeight.w600,
                                  AppColors.primaryBlueColor),
                            ),
                          ),
                        ),
                        SizedBox(width: width * 0.04),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlueColor,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: AppText(
                              text: 'Add Ledger',
                              style:
                                  appTextStyle(16, FontWeight.w600, Colors.white),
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
