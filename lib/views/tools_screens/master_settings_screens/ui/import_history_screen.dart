import 'package:accounting_flutter/model/response_model/master_reponse_model/import_history_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/tools_screens/master_settings_screens/controller/master_settings_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ImportHistoryScreen extends StatefulWidget {
  const ImportHistoryScreen({super.key});

  @override
  State<ImportHistoryScreen> createState() => _ImportHistoryScreenState();
}

class _ImportHistoryScreenState extends State<ImportHistoryScreen> {
  int? _selectedBranchId; // null = All branches

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final branchController = Provider.of<BranchController>(context, listen: false);
    // Ensure branches are loaded for filter chips
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    if (!mounted) return;
    await Provider.of<MasterSettingsController>(context, listen: false)
        .fetchImportHistoryOnly();
  }

  List<ImportHistoryResponseModel> _filterHistory(List<ImportHistoryResponseModel> history) {
    if (_selectedBranchId == null) return history;
    final branchIdStr = _selectedBranchId.toString();
    return history.where((item) {
      if (item.branchIds == null || item.branchIds!.isEmpty) return false;
      final ids = item.branchIds!.split(',').map((s) => s.trim()).toList();
      return ids.contains(branchIdStr);
    }).toList();
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return "-";
    try {
      final date = DateTime.parse(dateStr).toLocal();
      final day = date.day.toString().padLeft(2, '0');
      final month = _monthName(date.month);
      final year = date.year;
      return "$day $month $year";
    } catch (_) {
      return dateStr;
    }
  }

  String _monthName(int month) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month];
  }

  String _formatSource(String? source) {
    if (source == null || source.isEmpty) return "File";
    switch (source.toLowerCase()) {
      case 'json':
        return 'Mapped JSON';
      case 'excel':
      case 'file':
        return 'Excel File';
      default:
        return source[0].toUpperCase() + source.substring(1);
    }
  }

  String _resolveBranchNames(String? branchIds, BuildContext context) {
    if (branchIds == null || branchIds.isEmpty) return "-";
    final branchController = Provider.of<BranchController>(context, listen: false);
    final ids = branchIds.split(',').map((s) => s.trim()).toList();
    final names = ids.map((idStr) {
      final id = int.tryParse(idStr);
      if (id == null) return idStr;
      try {
        final branch = branchController.branches.firstWhere((b) => b.id == id);
        return branch.branchName ?? "Branch $id";
      } catch (_) {
        return "Branch $id";
      }
    }).toList();
    return names.join(', ');
  }

  void _showDetailSheet(BuildContext context, ImportHistoryResponseModel item) {
    final imported = item.imported ?? 0;
    final skipped = item.skipped ?? 0;
    final errors = item.errors ?? 0;
    final total = item.totalRows ?? 0;
    final branchNames = _resolveBranchNames(item.branchIds, context);

    // Status
    Color statusColor;
    String statusLabel;
    IconData statusIcon;
    if (errors > 0 && imported == 0) {
      statusColor = Colors.red;
      statusLabel = "Failed";
      statusIcon = Icons.error_outline_rounded;
    } else if (errors > 0) {
      statusColor = Colors.orange;
      statusLabel = "Partial";
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusColor = Colors.green;
      statusLabel = "Success";
      statusIcon = Icons.check_circle_outline_rounded;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Fixed header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Column(
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(statusIcon, size: 20, color: statusColor),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Import Details",
                                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "$statusLabel • ${_formatDate(item.importedAt)}",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pop(ctx),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.close, size: 18, color: Colors.grey.shade600),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Divider(height: 1, color: Colors.grey.shade200),
                      ],
                    ),
                  ),

                  // Scrollable content
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      children: [
                        // Stats row
                        Row(
                          children: [
                            _statChip("Total", total, AppColors.primaryBlueColor),
                            const SizedBox(width: 8),
                            _statChip("Imported", imported, Colors.green),
                            const SizedBox(width: 8),
                            _statChip("Skipped", skipped, Colors.orange),
                            const SizedBox(width: 8),
                            _statChip("Errors", errors, Colors.red),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Info card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            children: [
                              _detailRow(Icons.description_outlined, "File", item.fileName ?? "-"),
                              Divider(height: 16, color: Colors.grey.shade200),
                              _detailRow(Icons.source_outlined, "Source", _formatSource(item.source)),
                              Divider(height: 16, color: Colors.grey.shade200),
                              _detailRow(Icons.store_outlined, "Branches", branchNames),
                            ],
                          ),
                        ),

                        // Summary section
                        if (skipped > 0 || errors > 0 || imported > 0) ...[
                          const SizedBox(height: 20),
                          Text(
                            "Summary",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (imported > 0)
                            _summaryTile(
                              icon: Icons.check_circle_outline_rounded,
                              color: Colors.green,
                              title: "$imported items imported successfully",
                              subtitle: "Added to ${branchNames.length > 25 ? 'selected branches' : branchNames}",
                            ),
                          if (skipped > 0)
                            _summaryTile(
                              icon: Icons.skip_next_rounded,
                              color: Colors.orange,
                              title: "$skipped items skipped",
                              subtitle: "These items already exist or were duplicates",
                            ),
                          if (errors > 0)
                            _summaryTile(
                              icon: Icons.error_outline_rounded,
                              color: Colors.red,
                              title: "$errors items failed",
                              subtitle: "These items had invalid or missing data",
                            ),
                        ],


                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade400),
        const SizedBox(width: 10),
        SizedBox(
          width: 70,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.12)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: const CustomAppBar(
        title: "Import History",
        showBackButton: true,
      ),
      body: Consumer<MasterSettingsController>(
        builder: (context, controller, _) {
          if (controller.isLoadingHistoryPage) {
            return Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryBlueColor,
              ),
            );
          }

          if (controller.importHistory.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.history_rounded,
                      size: 48,
                      color: Colors.grey.shade400,
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppText(
                    text: "No import history yet",
                    style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 6),
                  AppText(
                    text: "Your import records will appear here",
                    style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                  ),
                ],
              ),
            );
          }

          final branchController = Provider.of<BranchController>(context, listen: false);
          final branches = branchController.branches;
          final filtered = _filterHistory(controller.importHistory);

          return RefreshIndicator(
            color: AppColors.primaryBlueColor,
            onRefresh: () => controller.fetchImportHistoryOnly(),
            child: Column(
              children: [
                // Branch filter chips
                if (branches.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip(
                            label: "All",
                            isSelected: _selectedBranchId == null,
                            onTap: () => setState(() => _selectedBranchId = null),
                          ),
                          const SizedBox(width: 8),
                          ...branches.map((branch) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _buildFilterChip(
                              label: branch.branchName ?? "Branch ${branch.id}",
                              isSelected: _selectedBranchId == branch.id,
                              onTap: () => setState(() => _selectedBranchId = branch.id),
                            ),
                          )),
                        ],
                      ),
                    ),
                  ),

                // Record count
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      AppText(
                        text: "${filtered.length} record${filtered.length != 1 ? 's' : ''}",
                        style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                      ),
                    ],
                  ),
                ),

                // Filtered list
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.filter_list_off_rounded, size: 48, color: Colors.grey.shade300),
                              const SizedBox(height: 12),
                              AppText(
                                text: "No imports for this branch",
                                style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            return GestureDetector(
                              onTap: () => _showDetailSheet(context, item),
                              child: _buildHistoryCard(context, item),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : AppColors.whiteColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlueColor : Colors.grey.shade300,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlueColor.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context, ImportHistoryResponseModel item) {
    final imported = item.imported ?? 0;
    final skipped = item.skipped ?? 0;
    final errors = item.errors ?? 0;
    final total = item.totalRows ?? 0;

    // Determine status color
    Color statusColor;
    String statusLabel;
    IconData statusIcon;
    if (errors > 0 && imported == 0) {
      statusColor = Colors.red;
      statusLabel = "Failed";
      statusIcon = Icons.error_outline_rounded;
    } else if (errors > 0) {
      statusColor = Colors.orange;
      statusLabel = "Partial";
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusColor = Colors.green;
      statusLabel = "Success";
      statusIcon = Icons.check_circle_outline_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: status badge + date
          Row(
            children: [
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Source badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _formatSource(item.source),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey.shade400),
            ],
          ),

          const SizedBox(height: 12),

          // File name (if available)
          if (item.fileName != null && item.fileName!.isNotEmpty) ...[
            Row(
              children: [
                Icon(Icons.description_outlined, size: 16, color: Colors.grey.shade500),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    item.fileName!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],

          // Stats row
          Row(
            children: [
              _statChip("Total", total, Colors.blue),
              const SizedBox(width: 8),
              _statChip("Imported", imported, Colors.green),
              const SizedBox(width: 8),
              _statChip("Skipped", skipped, Colors.orange),
              const SizedBox(width: 8),
              _statChip("Errors", errors, Colors.red),
            ],
          ),

          const SizedBox(height: 12),

          // Bottom row: date + branch
          Row(
            children: [
              Icon(Icons.calendar_today_rounded, size: 13, color: Colors.grey.shade400),
              const SizedBox(width: 4),
              Text(
                _formatDate(item.importedAt),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade500,
                ),
              ),
              const Spacer(),
              if (item.branchIds != null && item.branchIds!.isNotEmpty) ...[
                Icon(Icons.store_outlined, size: 14, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    _resolveBranchNames(item.branchIds, context),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w500,
                color: color.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
