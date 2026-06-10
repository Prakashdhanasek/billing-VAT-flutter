import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/controller/branch_table_controller.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/model/branch_table_response_model.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/widgets/edit_table_dialog.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class TableScreen extends StatefulWidget {
  const TableScreen({super.key});

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  final TextEditingController _searchController = TextEditingController();
  late BranchTableController _tableController;

  @override
  void initState() {
    super.initState();
    _tableController = context.read<BranchTableController>();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final branchController = Provider.of<BranchController>(
        context,
        listen: false,
      );
      await branchController.getBranches(context: context);

      if (branchController.branches.isNotEmpty && mounted) {
        final firstBranch = branchController.branches.first;
        final tableController = context.read<BranchTableController>();
        tableController.setSelectedBranchId(firstBranch.id);
        if (firstBranch.id != null) {
          tableController.fetchBranchTables(
            context: context,
            branchId: firstBranch.id!,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tableController.resetSearchOnDispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final tableController = context.read<BranchTableController>();
    if (tableController.selectedBranchId != null) {
      await tableController.fetchBranchTables(
        context: context,
        branchId: tableController.selectedBranchId!,
      );
    }
  }

  void _onSearchChanged(String value) {
    context.read<BranchTableController>().searchTables(value);
  }

  void _showEditTableDialog(BranchTable table) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => EditTableDialog(
        table: table,
        onUpdated: _onRefresh,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Tables",
        showBackButton: true,
        actions: [
          // Branch Selector
          Consumer<BranchController>(
            builder: (context, branchController, child) {
              final tableController = context.watch<BranchTableController>();
              return Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: tableController.selectedBranchId,
                    isDense: true,
                    hint: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.store_rounded,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "Branch",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Colors.grey.shade600,
                      size: 18,
                    ),
                    selectedItemBuilder: (context) {
                      return branchController.branches.map((branch) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.store_rounded,
                              size: 16,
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
                      if (value != null) {
                        final ctrl = context.read<BranchTableController>();
                        ctrl.setSelectedBranchId(value);
                        _searchController.clear();
                        ctrl.searchTables('');
                        ctrl.fetchBranchTables(
                          context: context,
                          branchId: value,
                        );
                      }
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.015,
          horizontal: width * 0.05,
        ),
        child: Column(
          children: [
            // Overview Card
            Consumer<BranchTableController>(
              builder: (context, controller, child) {
                final totalTables = controller.branchTableData?.tableCount ?? 0;
                final branchName =
                    controller.branchTableData?.branchName ?? '--';
                return Container(
                  width: width,
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.04,
                    vertical: height * 0.015,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.whiteColor,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        spreadRadius: 0,
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _buildOverviewItem(
                        icon: Icons.table_restaurant_rounded,
                        label: 'Total Tables',
                        value: '$totalTables',
                        color: AppColors.primaryBlueColor,
                      ),
                     
                    ],
                  ),
                );
              },
            ),
            SizedBox(height: height * 0.018),

            // Search
            SizedBox(
              height: height * 0.06,
              child: SearchFieldWidget(
                controller: _searchController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 5,
                ),
                hintText: 'Search table...',
                onChanged: _onSearchChanged,
                onClear: () {
                  _searchController.clear();
                  _onSearchChanged('');
                },
              ),
            ),
            SizedBox(height: height * 0.015),

            // Table List
            Expanded(
              child: Consumer<BranchTableController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (controller.filteredTables.isEmpty) {
                    return RefreshIndicator(
                      color: AppColors.primaryBlueColor,
                      onRefresh: _onRefresh,
                      child: ListView(
                        children: [
                          SizedBox(height: height * 0.15),
                          Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.table_restaurant_outlined,
                                  size: 64,
                                  color: AppColors.mediumGrey.withOpacity(0.4),
                                ),
                                const SizedBox(height: 16),
                                AppText(
                                  text: controller.searchQuery.isNotEmpty
                                      ? 'No tables match "${controller.searchQuery}"'
                                      : 'No tables found',
                                  style: appTextStyle(
                                    15,
                                    FontWeight.w500,
                                    AppColors.mediumGrey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primaryBlueColor,
                    onRefresh: _onRefresh,
                    child: ListView.separated(
                      itemCount: controller.filteredTables.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final table = controller.filteredTables[index];
                        return _buildTableCard(table, width, height);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: label,
                  style: appTextStyle(
                    11,
                    FontWeight.w500,
                    AppColors.mediumGrey,
                  ),
                ),
                const SizedBox(height: 2),
                AppText(
                  text: value,
                  style: appTextStyle(
                    14,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableCard(BranchTable table, double width, double height) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.04,
        vertical: height * 0.015,
      ),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            spreadRadius: 0,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: AppText(
                text: (table.tableName ?? table.tableNo ?? 'T')
                    .substring(0, 1)
                    .toUpperCase(),
                style: appTextStyle(
                  18,
                  FontWeight.w700,
                  AppColors.primaryBlueColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: table.tableName ?? '--',
                  style: appTextStyle(
                    15,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.restaurant,
                      size: 14,
                      color: AppColors.mediumGrey,
                    ),
                    const SizedBox(width: 4),
                    AppText(
                      text: table.tableType ?? '--',
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Edit button
          GestureDetector(
            onTap: () => _showEditTableDialog(table),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.fieldColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.edit_outlined,
                size: 18,
                color: AppColors.primaryBlueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
