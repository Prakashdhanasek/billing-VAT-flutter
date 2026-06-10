import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/controller/ledger_controller.dart';
import 'package:accounting_flutter/widgets/CustomDropdownWidget.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AddAccountGroupDialog extends StatefulWidget {
  const AddAccountGroupDialog({super.key});

  @override
  State<AddAccountGroupDialog> createState() => _AddAccountGroupDialogState();
}

class _AddAccountGroupDialogState extends State<AddAccountGroupDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _groupNameController = TextEditingController();
  int? _selectedBaseGroupId;

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

 @override
  void initState() {
    super.initState();
     WidgetsBinding.instance.addPostFrameCallback((_) {


      context.read<LedgerController>().fetchAllBaseGroup(context: context);
    });
  }


  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ledgerController =
        Provider.of<LedgerController>(context, listen: false);
    final success = await ledgerController.createAccountGroup(
      context: context,
      groupName: _groupNameController.text.trim(),
      baseGroupId: _selectedBaseGroupId!,
    );
    if (success && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bool isTablet = mediaQuery.size.width >= 600;
    final double width = mediaQuery.size.width;
    final double height = mediaQuery.size.height;

    if (isTablet) {
      return _buildTabletDialog(width, height, mediaQuery);
    }
    return _buildMobileSheet(width, height, mediaQuery);
  }

  Widget _buildTabletDialog(
      double width, double height, MediaQueryData mediaQuery) {
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isLandscape ? width * 0.25 : width * 0.1,
        vertical: isLandscape ? height * 0.1 : height * 0.2,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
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
            autovalidateMode: AutovalidateMode.disabled,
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
                        child: Icon(Icons.folder_outlined,
                            color: AppColors.primaryBlueColor, size: 20),
                      ),
                      const SizedBox(width: 12),
                      AppText(
                        text: 'Add Account Group',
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
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Group Name
                        TextFormField(
                          controller: _groupNameController,
                          cursorColor: AppColors.primaryBlueColor,
                          inputFormatters: [CapitalizeFirstLetterFormatter()],
                          decoration: InputDecoration(
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Group Name',
                                    style: appTextStyle(13, FontWeight.w500,
                                        AppColors.primaryBlueColor)),
                                Text(' *',
                                    style: appTextStyle(
                                        13, FontWeight.w500, Colors.red)),
                              ],
                            ),
                            floatingLabelBehavior: FloatingLabelBehavior.always,
                            hintText: 'Enter Group Name',
                            hintStyle: appTextStyle(
                                12, FontWeight.w500, AppColors.mediumGrey),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                    color: Colors.grey[300]!, width: 1)),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                    color: Colors.grey[300]!, width: 1)),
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
                            if (value == null || value.isEmpty) {
                              return 'Group Name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        // Base Group Dropdown
                        Consumer<LedgerController>(
                          builder: (context, ledgerController, child) {
                            final baseGroups = ledgerController.getBaseGroup;
                            return CustomDropdownWidget<int>(
                              value: _selectedBaseGroupId,
                              items: baseGroups
                                  .where((g) => g.id != null)
                                  .map((g) => g.id!)
                                  .toList(),
                              labelText: 'Base Group',
                              hintText: 'Select Base Group',
                              isRequired: true,
                              itemDisplayName: (id) {
                                final g = baseGroups.firstWhere((g) => g.id == id);
                                return g.name ?? 'Unknown Group';
                              },
                              onChanged: (value) =>
                                  setState(() => _selectedBaseGroupId = value),
                              validator: (value) => value == null
                                  ? 'Please select a base group'
                                  : null,
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
                // Footer
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                  decoration: BoxDecoration(
                    border: Border(
                        top: BorderSide(
                            color: Colors.grey.withOpacity(0.2), width: 1)),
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
                        child: Consumer<LedgerController>(
                          builder: (context, controller, _) {
                            return ElevatedButton.icon(
                              onPressed: controller.isLoading ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryBlueColor,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: controller.isLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white),
                                    )
                                  : const Icon(Icons.check,
                                      color: Colors.white, size: 18),
                              label: AppText(
                                text: 'Add Group',
                                style: appTextStyle(
                                    15, FontWeight.w600, Colors.white),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
              autovalidateMode: AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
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
                      text: 'Add Account Group',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.03),

                  // Group Name
                  TextFormField(
                    controller: _groupNameController,
                    cursorColor: AppColors.primaryBlueColor,
                    inputFormatters: [CapitalizeFirstLetterFormatter()],
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Group Name',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Enter Group Name',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      labelStyle: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Group Name is required';
                      }
                      return null;
                    },
                  ),

                  SizedBox(height: height * 0.018),

                  // Base Group Dropdown
                  Consumer<LedgerController>(
                    builder: (context, ledgerController, child) {
                      final baseGroups = ledgerController.getBaseGroup;

                      return CustomDropdownWidget<int>(
                        value: _selectedBaseGroupId,
                        items: baseGroups
                            .where((group) => group.id != null)
                            .map((group) => group.id!)
                            .toList(),
                        labelText: 'Base Group',
                        hintText: 'Select Base Group',
                        isRequired: true,
                        itemDisplayName: (id) {
                          final group = baseGroups.firstWhere(
                            (g) => g.id == id,
                          );
                          return group.name ?? 'Unknown Group';
                        },
                        onChanged: (value) {
                          setState(() {
                            _selectedBaseGroupId = value;
                          });
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Please select a base group';
                          }
                          return null;
                        },
                      );
                    },
                  ),

                  SizedBox(height: height * 0.03),

                  // Buttons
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
                            onPressed: () async {
                              await _submit();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlueColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: AppText(
                              text: 'Add Group',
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
}
