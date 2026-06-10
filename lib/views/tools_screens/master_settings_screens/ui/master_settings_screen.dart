import 'dart:developer';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/tools_screens/master_settings_screens/controller/master_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/master_settings_screens/ui/import_history_screen.dart';
import 'package:accounting_flutter/views/tools_screens/master_settings_screens/widget/master_settings_uicard.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class MasterSettingsScreen extends StatefulWidget {
  const MasterSettingsScreen({super.key});

  @override
  State<MasterSettingsScreen> createState() => _MasterSettingsScreenState();
}

class _MasterSettingsScreenState extends State<MasterSettingsScreen> {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final branchController = Provider.of<BranchController>(context, listen: false);
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    if (!mounted) return;
    final branches = branchController.branches;
    Provider.of<MasterSettingsController>(context, listen: false)
        .fetchImportHistory(context: context, branches: branches);
  }

  void _startImport() {
    final branchController = Provider.of<BranchController>(context, listen: false);
    final branches = branchController.branches;

    if (branches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No branches found. Please try again.")),
      );
      return;
    }

    // Always show branch selection dialog
    _showBranchSelectionDialog(branches);
  }

  void _showBranchSelectionDialog(List<GetBranchResponseModel> branches) {
    final selectedBranchIds = <int>{};
    bool selectAll = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              insetPadding: const EdgeInsets.symmetric(horizontal: 24),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Select Branches",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Items will be imported to selected branches",
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Select All
                    InkWell(
                      onTap: () {
                        setDialogState(() {
                          selectAll = !selectAll;
                          if (selectAll) {
                            selectedBranchIds.addAll(
                              branches.where((b) => b.id != null).map((b) => b.id!),
                            );
                          } else {
                            selectedBranchIds.clear();
                          }
                        });
                      },
                      child: Row(
                        children: [
                          Checkbox(
                            value: selectAll,
                            activeColor: const Color(0xFF2563EB),
                            onChanged: (val) {
                              setDialogState(() {
                                selectAll = val ?? false;
                                if (selectAll) {
                                  selectedBranchIds.addAll(
                                    branches.where((b) => b.id != null).map((b) => b.id!),
                                  );
                                } else {
                                  selectedBranchIds.clear();
                                }
                              });
                            },
                          ),
                          const Text(
                            "Select All",
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),

                    Divider(color: Colors.grey.shade200),

                    // Branch list
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 250),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: branches.length,
                        itemBuilder: (_, index) {
                          final branch = branches[index];
                          final isSelected = selectedBranchIds.contains(branch.id);
                          return InkWell(
                            onTap: () {
                              setDialogState(() {
                                if (isSelected) {
                                  selectedBranchIds.remove(branch.id);
                                  selectAll = false;
                                } else if (branch.id != null) {
                                  selectedBranchIds.add(branch.id!);
                                  if (selectedBranchIds.length == branches.length) {
                                    selectAll = true;
                                  }
                                }
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: isSelected,
                                    activeColor: const Color(0xFF2563EB),
                                    onChanged: (val) {
                                      setDialogState(() {
                                        if (val == true && branch.id != null) {
                                          selectedBranchIds.add(branch.id!);
                                          if (selectedBranchIds.length == branches.length) {
                                            selectAll = true;
                                          }
                                        } else {
                                          selectedBranchIds.remove(branch.id);
                                          selectAll = false;
                                        }
                                      });
                                    },
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          branch.branchName ?? "Branch ${branch.id}",
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        if (branch.branchType != null)
                                          Text(
                                            branch.branchType!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade500,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: BorderSide(color: Colors.grey.shade300),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: const Text(
                              "Cancel",
                              style: TextStyle(color: Colors.black87),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: selectedBranchIds.isEmpty
                                ? null
                                : () {
                                    Navigator.pop(ctx);
                                    _performImport(selectedBranchIds.toList());
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              disabledBackgroundColor: Colors.grey.shade300,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: const Text(
                              "Continue",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _performImport(List<int> branchIds) async {
    log("Starting import preview with branchIds: $branchIds");
    final controller = Provider.of<MasterSettingsController>(context, listen: false);
    await controller.pickAndPreviewItems(
      context: context,
      branchIds: branchIds,
    );
    // Refresh data and show success snackbar after returning from import flow
    if (mounted) {
      if (controller.lastImportResult != null) {
        final imported = controller.lastImportResult!['imported'] ?? 0;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 10),
                Text('Import completed! $imported items imported successfully.'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Import Data",
        showBackButton: true,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ImportHistoryScreen()),
              );
            },
            icon: const Icon(
              Icons.history_rounded,
              color: Color(0xFF2563EB),
              size: 24,
            ),
            tooltip: "Import History",
          ),
        ],
      ),

      floatingActionButton: SizedBox(
        height: 50,
        child: FloatingActionButton.extended(
          onPressed: _startImport,
          backgroundColor: const Color(0xFF2563EB),
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          icon: Image.asset(AppAssets.importIcon, cacheHeight: 20, color: AppColors.whiteColor),
          label: Text(
            "Import",
            style: appTextStyle(16, FontWeight.w600, AppColors.whiteColor),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.015,
          horizontal: width * 0.05,
        ),
        child: Consumer<MasterSettingsController>(
          builder: (context, provider, child) {
            if (provider.isLoadingHistory) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF2563EB)),
              );
            }

            if (provider.importDataproducts.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.store_outlined, size: 56, color: Colors.grey.shade300),
                    const SizedBox(height: 12),
                    Text(
                      "No branches found",
                      style: appTextStyle(15, FontWeight.w600, Colors.grey.shade500),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Please add branches first",
                      style: appTextStyle(13, FontWeight.w400, Colors.grey.shade400),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              itemCount: provider.importDataproducts.length,
              itemBuilder: (context, index) {
                final product = provider.importDataproducts[index];
                final records = product["records"] ?? "0";
                final date = product["date"] ?? "";
                final hasData = records != "0" || date.isNotEmpty;
                final branchId = product["branchId"] as int?;

                return Padding(
                  padding: EdgeInsets.only(top: height * 0.015),
                  child: MasterSettingsUiCard(
                    leadingIcon: product["icon"],
                    title: product["title"],
                    records: "$records items imported",
                    date: hasData ? date : "No imports yet",
                    onTap: branchId != null
                        ? () => _performImport([branchId])
                        : null,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
