import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/views/tools_screens/barcode_settings_screen/controller/barcode_settings_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class BarcodeSettingsScreen extends StatefulWidget {
  const BarcodeSettingsScreen({super.key});

  @override
  State<BarcodeSettingsScreen> createState() => _BarcodeSettingsScreenState();
}

class _BarcodeSettingsScreenState extends State<BarcodeSettingsScreen> {
  int? _selectedBranchId;
  final TextEditingController _prefixController = TextEditingController();
  final TextEditingController _startingNumberController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final branchController = context.read<BranchController>();
      if (branchController.branches.isEmpty) {
        branchController.getBranches(context: context).then((_) {
          _selectDefaultBranch();
        });
      } else {
        _selectDefaultBranch();
      }
    });
  }

  void _selectDefaultBranch() {
    final branchController = context.read<BranchController>();
    if (branchController.branches.isNotEmpty) {
      setState(() {
        _selectedBranchId = branchController.branches.first.id;
      });
      _fetchSettings();
    }
  }

  void _fetchSettings() {
    if (_selectedBranchId != null) {
      context.read<BarcodeSettingsController>().fetchBarcodeSetting(
            context: context,
            branchId: _selectedBranchId!,
          ).then((_) => _populateFields());
    }
  }

  void _populateFields() {
    final setting = context.read<BarcodeSettingsController>().barcodeSetting;
    if (setting != null) {
      _prefixController.text = setting.barcodePrefix ?? '';
      _startingNumberController.text = setting.startingNumber?.toString() ?? '';
    } else {
      _prefixController.clear();
      _startingNumberController.clear();
    }
  }

  void _saveSettings() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBranchId == null) return;

    context.read<BarcodeSettingsController>().updateBarcodeSetting(
          context: context,
          branchId: _selectedBranchId!,
          barcodePrefix: _prefixController.text.trim(),
          startingNumber: int.tryParse(_startingNumberController.text.trim()) ?? 0,
        );
  }

  @override
  void dispose() {
    _prefixController.dispose();
    _startingNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        title: 'Barcode Settings',
        centerTitle: false,
        callback: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            context.read<NavigationController>().updateIndex(0);
          }
        },
        actions: [
          Consumer<BranchController>(
            builder: (context, branchController, child) {
              if (branchController.branches.isEmpty) {
                return const SizedBox.shrink();
              }
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _selectedBranchId,
                    isDense: true,
                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primaryBlueColor,
                      size: 18,
                    ),
                    selectedItemBuilder: (context) {
                      return branchController.branches.map((branch) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.store_rounded,
                              size: 14,
                              color: AppColors.primaryBlueColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              branch.branchName ?? 'Branch',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryBlueColor,
                              ),
                            ),
                          ],
                        );
                      }).toList();
                    },
                    items: branchController.branches.map((branch) {
                      return DropdownMenuItem<int>(
                        value: branch.id,
                        child: Text(
                          branch.branchName ?? 'Branch',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedBranchId = value;
                      });
                      _fetchSettings();
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<BarcodeSettingsController>(
        builder: (context, controller, child) {
          if (controller.isLoading) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryBlueColor,
              ),
            );
          }

          if (controller.errorMessage != null && controller.barcodeSetting == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppColors.mediumGrey,
                  ),
                  const SizedBox(height: 16),
                  AppText(
                    text: 'Failed to load barcode settings',
                    style: appTextStyle(16, FontWeight.w600, AppColors.mediumGrey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _fetchSettings,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                    ),
                    child: const Text('Retry', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
          }

          // Populate fields when data is loaded
          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: 'Barcode Prefix',
                    style: appTextStyle(14, FontWeight.w600, AppColors.darkGrey),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _prefixController,
                    decoration: InputDecoration(
                      hintText: 'Enter barcode prefix',
                      hintStyle: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.mediumGrey),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.mediumGrey),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.primaryBlueColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter barcode prefix';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  AppText(
                    text: 'Starting Number',
                    style: appTextStyle(14, FontWeight.w600, AppColors.darkGrey),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _startingNumberController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Enter starting number',
                      hintStyle: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.mediumGrey),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.mediumGrey),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.primaryBlueColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter starting number';
                      }
                      if (int.tryParse(value.trim()) == null) {
                        return 'Please enter a valid number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: controller.isSaving ? null : _saveSettings,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: controller.isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Save',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
