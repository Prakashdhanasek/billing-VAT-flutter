import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/bottom_navigation_screen.dart';
import 'package:accounting_flutter/views/module_screen/controller/module_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ModuleSetScreen extends StatefulWidget {
  const ModuleSetScreen({super.key});

  @override
  State<ModuleSetScreen> createState() => _ModuleSetScreenState();
}

class _ModuleSetScreenState extends State<ModuleSetScreen> {
  int? _selectedModuleId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ModuleController>().fetchAllModules(context: context);
    });
  }

  String _formatModuleName(String? name) {
    if (name == null || name.isEmpty) return '';
    return name
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word.isNotEmpty
            ? '${word[0].toUpperCase()}${word.substring(1)}'
            : '')
        .join(' ');
  }

  String _getModuleDescription(String? moduleName) {
    if (moduleName == null) return '';
    if (moduleName.contains('kitchen') || moduleName.contains('kot')) {
      return 'Manage kitchen orders, table tracking & dine-in workflow';
    } else if (moduleName.toLowerCase() == 'retail') {
      return 'POS billing, inventory tracking & stock management';
    }
    return 'Manage your business operations';
  }

  IconData _getModuleIcon(String? moduleName) {
    if (moduleName == null) return Icons.extension;
    if (moduleName.contains('kitchen') || moduleName.contains('kot')) {
      return Icons.restaurant_menu_rounded;
    } else if (moduleName.toLowerCase() == 'retail') {
      return Icons.point_of_sale_rounded;
    }
    return Icons.extension;
  }

  Color _getModuleAccentColor(String? moduleName) {
    if (moduleName == null) return AppColors.primaryBlueColor;
    if (moduleName.contains('kitchen') || moduleName.contains('kot')) {
      return AppColors.primaryBlueColor;
    } else if (moduleName.toLowerCase() == 'retail') {
      return AppColors.primaryBlueColor;
    }
    return AppColors.primaryBlueColor;
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Select Module",
        showBackButton: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: width * 0.05,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: height * 0.03),

              // Header Section
              Center(
                child: Container(
                  height: height * 0.08,
                  width: height * 0.08,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.widgets_rounded,
                    color: AppColors.primaryBlueColor,
                    size: 36,
                  ),
                ),
              ),
              SizedBox(height: height * 0.02),
              Center(
                child: AppText(
                  text: "Choose Your Module",
                  style: appTextStyle(
                    20,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
              ),
              SizedBox(height: height * 0.008),
              Center(
                child: AppText(
                  text: "Select the module that best fits your business needs",
                  style: appTextStyle(
                    13,
                    FontWeight.w400,
                    AppColors.mediumGrey,
                  ),
                ),
              ),
              SizedBox(height: height * 0.035),

              // Module List
              Expanded(
                child: Consumer<ModuleController>(
                  builder: (context, provider, child) {
                    if (provider.isLoading && provider.modules.isEmpty) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    if (provider.modules.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inbox_rounded,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            SizedBox(height: 12),
                            AppText(
                              text: "No modules available",
                              style: appTextStyle(
                                14,
                                FontWeight.w500,
                                AppColors.mediumGrey,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: EdgeInsets.only(bottom: height * 0.01),
                      itemCount: provider.modules.length,
                      separatorBuilder: (_, __) =>
                          SizedBox(height: height * 0.018),
                      itemBuilder: (context, index) {
                        final module = provider.modules[index];
                        final isSelected = _selectedModuleId == module.id;
                        final accentColor =
                            _getModuleAccentColor(module.moduleName);

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedModuleId = module.id;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOut,
                            padding: EdgeInsets.all(width * 0.04),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? accentColor.withOpacity(0.04)
                                  : AppColors.whiteColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? accentColor
                                    : Colors.grey.shade200,
                                width: isSelected ? 2 : 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isSelected
                                      ? accentColor.withOpacity(0.08)
                                      : Colors.black.withOpacity(0.04),
                                  blurRadius: isSelected ? 16 : 8,
                                  offset: const Offset(0, 4),
                                  spreadRadius: isSelected ? 1 : 0,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                // Module Icon
                                Container(
                                  height: height * 0.065,
                                  width: height * 0.065,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? accentColor.withOpacity(0.12)
                                        : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    _getModuleIcon(module.moduleName),
                                    color: isSelected
                                        ? accentColor
                                        : Colors.grey.shade500,
                                    size: 30,
                                  ),
                                ),
                                SizedBox(width: width * 0.04),

                                // Module Details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        text: _formatModuleName(
                                            module.moduleName),
                                        style: appTextStyle(
                                          15,
                                          FontWeight.w700,
                                          isSelected
                                              ? accentColor
                                              : AppColors.primaryTextColor,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      AppText(
                                        text: _getModuleDescription(
                                            module.moduleName),
                                        style: appTextStyle(
                                          12,
                                          FontWeight.w400,
                                          AppColors.mediumGrey,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: width * 0.02),

                                // Selection Radio
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  height: 26,
                                  width: 26,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? accentColor
                                          : Colors.grey.shade400,
                                      width: isSelected ? 2.5 : 1.5,
                                    ),
                                    color: isSelected
                                        ? accentColor
                                        : Colors.transparent,
                                  ),
                                  child: isSelected
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // Continue Button
              SizedBox(height: height * 0.015),
              Consumer<ModuleController>(
                builder: (context, provider, child) {
                  return CustomButton(
                    title: "Continue",
                    textColor: AppColors.whiteColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    borderRadius: 12,
                    onTap: _selectedModuleId == null
                        ? null
                        : () async {
                            // Find the selected module name
                            final selectedModule =
                                provider.modules.firstWhere(
                              (m) => m.id == _selectedModuleId,
                            );

                            final success =
                                await provider.assignUserModule(
                              context: context,
                              moduleId: _selectedModuleId!,
                              moduleName: selectedModule.moduleName,
                            );

                            if (success && mounted) {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const BottomNavigationScreen(),
                                ),
                              );
                            }
                          },
                    backgroundColor: _selectedModuleId == null
                        ? Colors.grey.shade300
                        : null,
                  );
                },
              ),
              SizedBox(height: height * 0.025),
            ],
          ),
        ),
      ),
    );
  }
}
